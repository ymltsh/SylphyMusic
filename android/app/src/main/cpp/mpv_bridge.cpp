#include <jni.h>
#include <dlfcn.h>
#include <cstdint>
#include <array>
#include <string>
#include <vector>
#include <utility>
#include <chrono>
#include <thread>
#include <deque>
#include <sstream>
#include <iomanip>
#include <locale>
#include <cmath>
#include <algorithm>
#include <cstdlib>

// Only the stable public libmpv client ABI is used. The shared library is the
// same ABI-specific libmpv bundled by media_kit_libs_android_audio.
struct mpv_handle;
struct mpv_event { int event_id; int error; uint64_t reply_userdata; void* data; };
struct mpv_event_end_file { int reason; int error; int64_t playlist_entry_id;
    int64_t playlist_insert_id; int playlist_insert_num_entries; };
struct Engine {
    void* library = nullptr;
    mpv_handle* handle = nullptr;
    mpv_handle* (*create)();
    int (*option)(mpv_handle*, const char*, const char*);
    int (*initialize)(mpv_handle*);
    int (*set)(mpv_handle*, const char*, const char*);
    int (*get)(mpv_handle*, const char*, int, void*);
    int (*command)(mpv_handle*, uint64_t, const char**);
    int (*command_sync)(mpv_handle*, const char**);
    mpv_event* (*wait)(mpv_handle*, double);
    void (*destroy)(mpv_handle*);
    char* (*get_string)(mpv_handle*, const char*);
    void (*free_mem)(void*);
    bool loaded = false, diagnostics = false, eq_applied = false;
    bool ended = false, error = false, seek = false, restarted = false;
    bool ao_init_failed = false, float_attempt = false;
    int float_option_status = 0, format_status = 0, ao_status = 0;
    std::string precision = "auto", requested_format = "unset", fallback_reason = "none";
    int reconfigs = 0;
    uint64_t diagnostic_sequence = 0;
    std::deque<std::string> records;
};
static double number(Engine* e, const char* property, double fallback = -1) {
    double value = fallback;
    return e->get(e->handle, property, 5, &value) >= 0 && std::isfinite(value) ? value : fallback;
}
static std::string token(Engine* e, const char* property) {
    char* raw = e->get_string(e->handle, property);
    std::string value = raw ? raw : "unknown"; if (raw) e->free_mem(raw);
    if (value.size() > 32 || value.empty()) return "unknown";
    for (char c : value) if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_')) return "unknown";
    return value;
}
static void record(Engine* e, const char* event) {
    if (!e->diagnostics) return;
    std::ostringstream out;
    double position = number(e,"time-pos");
    const auto backend = token(e,"current-ao");
    const auto format = token(e,"audio-out-params/format");
    const auto observed_fallback = e->fallback_reason != "none" ? e->fallback_reason
        : backend == "opensles" ? "audiotrack_init_failed"
        : format != "unknown" && e->requested_format != "unset" && format != e->requested_format
            ? "negotiated_format_differs" : "none";
    out << "{\"event\":\"" << event << "\",\"native_seq\":" << ++e->diagnostic_sequence
        << ",\"native_uptime_ms\":" << std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count()
        << ",\"position_ms\":" << (std::isfinite(position) ? static_cast<int64_t>(position*1000) : -1)
        << ",\"sample_rate\":" << static_cast<int>(number(e,"audio-out-params/samplerate",0))
        << ",\"decoded_sample_rate\":" << static_cast<int>(number(e,"audio-params/samplerate",0))
        << ",\"channels\":" << static_cast<int>(number(e,"audio-out-params/channel-count",0))
        << ",\"audio_mode\":\"" << backend << "\",\"format\":\"" << format
        << "\",\"decoded_format\":\"" << token(e,"audio-params/format")
        << "\",\"precision_mode\":\"" << e->precision
        << "\",\"requested_format\":\"" << e->requested_format
        << "\",\"fallback_reason\":\"" << observed_fallback
        << "\",\"float_option_error\":" << std::max(0,-e->float_option_status)
        << ",\"format_option_error\":" << std::max(0,-e->format_status)
        << ",\"ao_option_error\":" << std::max(0,-e->ao_status)
        << ",\"eq_active\":" << (e->eq_applied ? "true":"false")
        << ",\"output_reconfigs\":" << e->reconfigs << "}";
    if (e->records.size() == 128) e->records.pop_front();
    e->records.push_back(out.str());
}
static void events(Engine* e) {
    for (int i = 0; i < 512; ++i) {
        auto* event = e->wait(e->handle,0);
        if (!event || event->event_id == 0) break;
        switch (event->event_id) {
        case 6: e->loaded = false; break;
        case 8: e->loaded = true; record(e,"mpv_file_loaded"); break;
        case 18: ++e->reconfigs; record(e,"mpv_audio_reconfig"); break;
        case 20: e->seek = true; record(e,"mpv_seek"); break;
        case 21: e->restarted = true; record(e,"mpv_playback_restart"); break;
        case 7: {
            auto* end = static_cast<mpv_event_end_file*>(event->data);
            if (end && end->reason == 0 && e->loaded) e->ended = true;
            if (end && end->reason == 4) {
                e->error = true;
                // MPV_ERROR_AO_INIT_FAILED from the public client ABI.
                e->ao_init_failed = end->error == -14;
                if (e->ao_init_failed) record(e,"mpv_audio_init_failed");
            }
            e->loaded = false; break;
        }
        case 5: if (event->error < 0) e->error = true; break;
        }
    }
}
// A fixed 10-band software EQ; do not accept arbitrary user-provided filter graphs.
static const std::array<int,10> frequencies{{31,62,125,250,500,1000,2000,4000,8000,16000}};
static bool parse_eq(const std::string& spec, std::array<int,10>& gains) {
    if (spec == "off") {
        gains.fill(0);
        return true;
    }
    if (spec.empty() || spec.back() == ',') return false;
    std::istringstream in(spec);
    for (size_t i=0; i<gains.size(); ++i) {
        std::string chunk;
        if (!std::getline(in,chunk,',')) return false;
        if (chunk.empty() || chunk.size()>3) return false;
        char* end=nullptr;
        long value=std::strtol(chunk.c_str(),&end,10);
        if (!end || *end || value < -12 || value > 12) return false;
        gains[i]=static_cast<int>(value);
    }
    std::string trailing;
    return !std::getline(in,trailing,',');
}
static void apply_eq(Engine* e, const std::array<int,10>& gains) {
    const bool active=std::any_of(gains.begin(),gains.end(),[](int gain){return gain!=0;});
    if (!active) {
        // Do not touch other filters unless this instance installed our EQ.
        if (e->eq_applied && e->set(e->handle,"af","") < 0) {
            record(e,"eq_bypass_failed"); return;
        }
        e->eq_applied=false;
        record(e,"eq_bypassed"); return;
    }
    const int peak=*std::max_element(gains.begin(),gains.end());
    // Software attenuation provides some headroom; does not promise zero clipping.
    const double attenuation=std::pow(10.0,-(std::max(0,peak)+3.0)/20.0);
    std::ostringstream graph;
    graph.imbue(std::locale::classic());
    graph << "@sylphy_eq:lavfi=graph=[volume=" << std::fixed << std::setprecision(6) << attenuation;
    for (size_t i=0; i<gains.size(); ++i) {
        if (gains[i] != 0) graph << ",equalizer=f=" << frequencies[i] << ":t=q:w=1:g=" << gains[i];
    }
    graph << "]";
    if (e->set(e->handle,"af",graph.str().c_str()) < 0) {
        // Filter may be absent in a particular packaged FFmpeg. Keep playback alive.
        if (e->eq_applied) e->set(e->handle,"af","");
        e->eq_applied=false;
        record(e,"eq_filter_unavailable"); return;
    }
    e->eq_applied=true;
    record(e,"eq_filter_applied");
}
static void fail(JNIEnv* env) {
    env->ThrowNew(env->FindClass("java/lang/IllegalStateException"), "Native audio unavailable");
}
static std::string utf(JNIEnv* env, jstring value) {
    const char* s = env->GetStringUTFChars(value, nullptr);
    std::string result(s); env->ReleaseStringUTFChars(value, s); return result;
}
extern "C" JNIEXPORT jlong JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_create(JNIEnv* env, jobject) {
    auto* e = new Engine();
    e->library = dlopen("libmpv.so", RTLD_NOW | RTLD_LOCAL);
    if (!e->library) { delete e; fail(env); return 0; }
#define LOAD(field, symbol) e->field = reinterpret_cast<decltype(e->field)>(dlsym(e->library, symbol)); if (!e->field) { dlclose(e->library); delete e; fail(env); return 0; }
    LOAD(create, "mpv_create") LOAD(option, "mpv_set_option_string")
    LOAD(initialize, "mpv_initialize") LOAD(set, "mpv_set_property_string")
    LOAD(get, "mpv_get_property") LOAD(command, "mpv_command_async")
    LOAD(command_sync, "mpv_command")
    LOAD(get_string,"mpv_get_property_string") LOAD(free_mem,"mpv_free")
    LOAD(wait, "mpv_wait_event") LOAD(destroy, "mpv_terminate_destroy")
#undef LOAD
    // AudioTrack's FFmpeg JNI access needs the application's actual VM.
    auto set_vm = reinterpret_cast<int (*)(void*)>(dlsym(e->library, "mpv_lavc_set_java_vm"));
    JavaVM* vm = nullptr; env->GetJavaVM(&vm);
    if (set_vm) set_vm(vm);
    else {
        // Current mpv uses FFmpeg's public JavaVM registration instead of the
        // historical media-kit-specific mpv_lavc_set_java_vm extension.
        void* avcodec = dlopen("libavcodec.so",RTLD_NOW|RTLD_LOCAL);
        auto register_vm = avcodec ? reinterpret_cast<int (*)(void*,void*)>(dlsym(avcodec,"av_jni_set_java_vm")) : nullptr;
        if (!register_vm || register_vm(vm,nullptr)<0) { if (avcodec) dlclose(avcodec); dlclose(e->library); delete e; fail(env); return 0; }
        dlclose(avcodec);
    }
    e->handle = e->create();
    if (!e->handle) { dlclose(e->library); delete e; fail(env); return 0; }
    for (auto pair : {std::pair{"config", "no"}, {"vid", "no"}, {"idle", "yes"},
         {"pause", "yes"}, {"keep-open", "no"}, {"terminal", "no"},
         {"msg-level", "all=no"}, {"ao", "audiotrack,opensles"},
         {"gapless-audio", "no"}, {"sub-auto", "no"}, {"audio-pitch-correction", "yes"},
         {"network-timeout", "15"}, {"audio-fallback-to-null", "no"}}) e->option(e->handle, pair.first, pair.second);
    // Pinned mpv supports this option; explicitly request it and retain the
    // result for diagnostics. Never assume an accepted option proves output.
    e->float_option_status = e->option(e->handle, "audiotrack-pcm-float", "yes");
    if (e->initialize(e->handle) < 0) {
        e->destroy(e->handle); dlclose(e->library); delete e; fail(env); return 0;
    }
    return reinterpret_cast<jlong>(e);
}

// Called on the serialized worker after the old decoder has stopped, before
// loadfile. Float is tried on AudioTrack first: if it cannot initialize then
// Kotlin reopens once with s16 and the normal AudioTrack/OpenSL ES list.
extern "C" JNIEXPORT void JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_configurePrecision(
    JNIEnv* env, jobject, jlong ptr, jstring mode, jboolean prefer_float, jboolean retry) {
    auto* e = reinterpret_cast<Engine*>(ptr);
    e->precision = utf(env, mode);
    if (e->precision != "auto" && e->precision != "high" &&
        e->precision != "compatible") { fail(env); return; }
    e->fallback_reason = retry ? "float_ao_init_failed" : "none";
    e->float_attempt = prefer_float && !retry && e->float_option_status >= 0;
    if (prefer_float && !retry && e->float_option_status < 0)
        e->fallback_reason = "float_option_unavailable";
    if (e->float_attempt) {
        e->requested_format = "float";
        e->format_status = e->set(e->handle, "audio-format", "float");
        e->ao_status = e->set(e->handle, "ao", "audiotrack");
        if (e->format_status < 0 || e->ao_status < 0) {
            e->fallback_reason = "float_option_rejected";
            record(e,"audio_precision_option_rejected");
            e->float_attempt = false;
        }
    }
    if (!e->float_attempt) {
        e->format_status = e->set(e->handle, "audio-format", "s16");
        e->ao_status = e->set(e->handle, "ao", "audiotrack,opensles");
    }
    e->requested_format = e->float_attempt ? "float" : "s16";
    record(e,"audio_precision_configured");
    if (e->format_status < 0 || e->ao_status < 0) fail(env);
}
extern "C" JNIEXPORT void JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_stop(JNIEnv* env, jobject, jlong ptr) {
    auto* e = reinterpret_cast<Engine*>(ptr);
    const char* args[] = {"stop", nullptr};
    if (e->command_sync(e->handle, args) < 0) { fail(env); return; }
    auto deadline = std::chrono::steady_clock::now() + std::chrono::seconds(3);
    while (std::chrono::steady_clock::now() < deadline) {
        int idle = 0;
        if (e->get(e->handle, "idle-active", 3, &idle) >= 0 && idle) {
            for (int i = 0; i < 256; ++i) if (e->wait(e->handle, 0)->event_id == 0) break;
            e->loaded = false;
            return;
        }
        e->wait(e->handle, 0.05);
    }
    fail(env); // The caller must retain its lease if decoder shutdown is unconfirmed.
}
extern "C" JNIEXPORT void JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_set(JNIEnv* env, jobject, jlong ptr, jstring name, jstring value) {
    auto* e = reinterpret_cast<Engine*>(ptr);
    auto key=utf(env,name), text=utf(env,value);
    if (key=="sylphy-eq") {
        std::array<int,10> values;
        if (!parse_eq(text,values)) { record(e,"eq_invalid"); return; }
        apply_eq(e,values); // The native worker serializes live filter changes.
        return;
    }
    if (key=="sylphy-diagnostics") {
        e->diagnostics=text=="yes"; e->records.clear(); record(e,"native_audio_snapshot"); return;
    }
    if (e->set(e->handle,key.c_str(),text.c_str())<0) fail(env);
}
extern "C" JNIEXPORT void JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_command(JNIEnv* env, jobject, jlong ptr, jobjectArray args) {
    auto* e = reinterpret_cast<Engine*>(ptr);
    std::vector<std::string> strings;
    for (jsize i = 0; i < env->GetArrayLength(args); ++i) {
        auto value = static_cast<jstring>(env->GetObjectArrayElement(args, i));
        strings.push_back(utf(env, value)); env->DeleteLocalRef(value);
    }
    std::vector<const char*> values;
    for (auto& s : strings) values.push_back(s.c_str());
    values.push_back(nullptr);
    if (!strings.empty() && strings[0]=="loadfile") {
        // `af` is a persistent mpv property: retain EQ through seek and switch.
        e->ended=false; e->error=false; e->seek=false; e->restarted=false; e->ao_init_failed=false;
        record(e,"load_requested");
    }
    if (e->command(e->handle, 0, values.data()) < 0) fail(env);
    if (!strings.empty() && (strings[0] == "loadfile" || strings[0] == "stop")) e->loaded = false;
}
extern "C" JNIEXPORT jdoubleArray JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_sample(JNIEnv* env, jobject, jlong ptr) {
    auto* e = reinterpret_cast<Engine*>(ptr);
    events(e);
    double pos = -1, duration = -1; int paused = 1, buffering = 0;
    e->get(e->handle, "time-pos", 5, &pos); // MPV_FORMAT_DOUBLE
    e->get(e->handle, "duration", 5, &duration);
    e->get(e->handle, "pause", 3, &paused); // MPV_FORMAT_FLAG
    e->get(e->handle, "paused-for-cache", 3, &buffering);
    double values[] = {pos * 1000, duration * 1000, double(paused), double(buffering), double(e->ended), double(e->error), double(e->loaded), double(e->seek), double(e->restarted), double(e->ao_init_failed), double(e->float_attempt)};
    e->ended=false; e->error=false; e->seek=false; e->restarted=false; e->ao_init_failed=false;
    constexpr jsize count = sizeof(values) / sizeof(values[0]);
    auto result = env->NewDoubleArray(count);
    env->SetDoubleArrayRegion(result, 0, count, values);
    return result;
}
extern "C" JNIEXPORT jstring JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_diagnostics(JNIEnv* env,jobject,jlong ptr) {
    auto* e=reinterpret_cast<Engine*>(ptr); std::string json="[";
    for (auto& record:e->records) { if (json.size()>1) json+=","; json+=record; }
    json+="]"; e->records.clear(); return env->NewStringUTF(json.c_str());
}
extern "C" JNIEXPORT void JNICALL
Java_com_ymltsh_sylphymusic_playback_NativeMpvEngine_destroy(JNIEnv*, jobject, jlong ptr) {
    auto* e = reinterpret_cast<Engine*>(ptr); e->destroy(e->handle); dlclose(e->library); delete e;
}
