#ifndef _WIN32
#define _POSIX_C_SOURCE 200809L
#endif
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#define SQ_EXPORT __declspec(dllexport)
#else
#include <time.h>
#define SQ_EXPORT __attribute__((visibility("default")))
#endif
#include "quickjs.h"

enum { SQ_MAX_INPUT = 4 * 1024 * 1024, SQ_MAX_OUTPUT = 1024 * 1024 };
typedef struct {
    JSRuntime *rt;
    JSContext *ctx;
    uint64_t deadline;
    char *result;
    int32_t length;
} SqRuntime;

static uint64_t now_ms(void) {
#ifdef _WIN32
    return (uint64_t)GetTickCount64();
#else
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0;
    return (uint64_t)ts.tv_sec * 1000 + (uint64_t)ts.tv_nsec / 1000000;
#endif
}

static int interrupt_js(JSRuntime *rt, void *opaque) {
    (void)rt;
    SqRuntime *vm = (SqRuntime *)opaque;
    return now_ms() >= vm->deadline;
}

static void clear_exception(JSContext *ctx) {
    if (ctx) JS_FreeValue(ctx, JS_GetException(ctx));
}

SQ_EXPORT uint8_t *sq_alloc(int32_t bytes) {
    if (bytes <= 0 || bytes > SQ_MAX_INPUT + 1) return NULL;
    return (uint8_t *)malloc((size_t)bytes);
}

SQ_EXPORT void sq_free(void *ptr) {
    free(ptr);
}

SQ_EXPORT SqRuntime *sq_new(int32_t heap_bytes, int32_t stack_bytes) {
    if (heap_bytes <= 0 || stack_bytes <= 0) return NULL;
    SqRuntime *vm = (SqRuntime *)calloc(1, sizeof(*vm));
    if (!vm) return NULL;
    vm->rt = JS_NewRuntime();
    if (!vm->rt) {
        free(vm);
        return NULL;
    }
    JS_SetMemoryLimit(vm->rt, (size_t)heap_bytes);
    JS_SetMaxStackSize(vm->rt, (size_t)stack_bytes);
    JS_SetCanBlock(vm->rt, false);
    vm->ctx = JS_NewContext(vm->rt);
    if (!vm->ctx) {
        JS_FreeRuntime(vm->rt);
        free(vm);
        return NULL;
    }
    // No quickjs-libc, module loader, OS functions or native objects.
    JS_SetInterruptHandler(vm->rt, interrupt_js, vm);
    return vm;
}

SQ_EXPORT void sq_delete(SqRuntime *vm) {
    if (!vm) return;
    JS_UpdateStackTop(vm->rt);
    free(vm->result);
    JS_FreeContext(vm->ctx);
    JS_FreeRuntime(vm->rt);
    free(vm);
}

// 0: success, -1: exception/protocol error, -2: execution budget exceeded.
// A failed VM is not reused by the worker. Result bytes live until next eval.
SQ_EXPORT int32_t sq_eval(SqRuntime *vm, const uint8_t *source,
                         int32_t length, int32_t budget_ms) {
    if (!vm || !source || length < 0 || length > SQ_MAX_INPUT ||
        budget_ms <= 0 || budget_ms > 5000) return -1;
    free(vm->result);
    vm->result = NULL;
    vm->length = 0;
    JS_UpdateStackTop(vm->rt);
    vm->deadline = now_ms() + (uint64_t)budget_ms;
    JSValue value = JS_Eval(vm->ctx, (const char *)source, (size_t)length,
                            "<sylphy-plugin>", JS_EVAL_TYPE_GLOBAL);
    if (JS_IsException(value)) {
        clear_exception(vm->ctx);
        JS_FreeValue(vm->ctx, value);
        return now_ms() >= vm->deadline ? -2 : -1;
    }
    const char *bytes = "null";
    const char *owned = NULL;
    size_t size = 4;
    if (JS_IsString(value)) {
        owned = JS_ToCStringLen(vm->ctx, &size, value);
        if (!owned) {
            clear_exception(vm->ctx);
            JS_FreeValue(vm->ctx, value);
            return -1;
        }
        bytes = owned;
    }
    if (size <= SQ_MAX_OUTPUT) {
        vm->result = (char *)malloc(size + 1);
        if (vm->result) {
            memcpy(vm->result, bytes, size);
            vm->result[size] = '\0';
            vm->length = (int32_t)size;
        }
    }
    if (owned) JS_FreeCString(vm->ctx, owned);
    JS_FreeValue(vm->ctx, value);
    if (!vm->result) return -1;

    // Bound promise microtask chains as well as synchronous JS execution.
    int jobs = 0;
    while (JS_IsJobPending(vm->rt)) {
        if (++jobs > 1024 || now_ms() >= vm->deadline) return -2;
        JSContext *job_ctx = NULL;
        if (JS_ExecutePendingJob(vm->rt, &job_ctx) < 0) {
            clear_exception(job_ctx);
            return now_ms() >= vm->deadline ? -2 : -1;
        }
    }
    return now_ms() >= vm->deadline ? -2 : 0;
}

SQ_EXPORT const uint8_t *sq_result(SqRuntime *vm) {
    return vm ? (const uint8_t *)vm->result : NULL;
}

SQ_EXPORT int32_t sq_result_length(SqRuntime *vm) {
    return vm ? vm->length : -1;
}
