import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart' as digest;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:synchronized/synchronized.dart';
import 'plugin_host.dart';
import '../data/app_db.dart';

class PluginPeerIdentity {
  PluginPeerIdentity(this.keyPair,this.publicKey);
  final KeyPair keyPair;
  final List<int> publicKey;
  String get id=>fingerprint(publicKey);
  static String fingerprint(List<int> key)=>digest.sha256.convert(key).toString();

  static bool validName(Object? name)=>name is String && name.trim().isNotEmpty && name.length<=48 &&
      !name.contains(RegExp(r'[\x00-\x1f\x7f]'));
  static List<int> proof(String purpose,String transcript,bool client,String name)=>
      utf8.encode(jsonEncode(['sylphy-peer-proof-v1',purpose,transcript,client?'client':'server',name]));

  Future<JsonObject> hello(String purpose,String transcript,bool client,{String name='设备'})async{
    if(!validName(name))throw const PluginException('invalid_argument');
    final signed=await Ed25519().sign(proof(purpose,transcript,client,name),keyPair:keyPair);
    return {'type':'identity','name':name,'publicKey':base64Encode(publicKey),'signature':base64Encode(signed.bytes)};
  }

  static Future<String> verify(Map<String,dynamic> hello,String purpose,String transcript,bool client)async{
    try{
      final name=hello['name'];
      if(hello['type']!='identity' || !validName(name))throw const FormatException();
      final key=base64Decode(hello['publicKey'] as String);
      final sig=base64Decode(hello['signature'] as String);
      if(key.length!=32 || sig.length!=64 ||
          !await Ed25519().verify(proof(purpose,transcript,client,name as String),
            signature:Signature(sig,publicKey:SimplePublicKey(key,type:KeyPairType.ed25519)))){
        throw const FormatException();
      }
      return fingerprint(key);
    }catch(_){throw const PluginException('peer_identity_invalid');}
  }
}

/// One installation identity; user consent records are ordinary local
/// settings, scoped to the requesting plugin. No business device registry.
class PluginPeerTrust {
  PluginPeerTrust(AppDb db)
      : _readSeed=(()=>_storage.read(key:_identityKey)),
        _writeSeed=((value)=>_storage.write(key:_identityKey,value:value)),
        _readPins=((plugin)=>db.setting(_pinKey(plugin))),
        _writePins=((plugin,value)=>db.setSetting(_pinKey(plugin),value));
  PluginPeerTrust.withStorage({
    required Future<String?> Function() readSeed,
    required Future<void> Function(String) writeSeed,
    required Future<String?> Function(String) readPins,
    required Future<void> Function(String,String) writePins,
  }):_readSeed=readSeed,_writeSeed=writeSeed,_readPins=readPins,_writePins=writePins;

  static const _storage=FlutterSecureStorage();
  static const _identityKey='plugins.device-identity.v1';
  static String _pinKey(String plugin)=>'plugins.peer-consent.v2.$plugin';
  final Future<String?> Function() _readSeed;
  final Future<void> Function(String) _writeSeed;
  final Future<String?> Function(String) _readPins;
  final Future<void> Function(String,String) _writePins;
  final _lock=Lock();
  PluginPeerIdentity? _identity;
  static bool validId(Object? id)=>id is String && RegExp(r'^[a-f0-9]{64}$').hasMatch(id);

  Future<Map<String,String>> _pins(String plugin) async {
    final raw=await _readPins(plugin);
    if(raw==null)return {};
    final value=jsonDecode(raw);
    if(value is! Map || value.entries.any((e)=>!validId(e.key)||!PluginPeerIdentity.validName(e.value))){
      throw const FormatException('Invalid peer consent');
    }
    return Map<String,String>.from(value);
  }

  Future<PluginPeerIdentity> identity() => _lock.synchronized(()async{
    if(_identity!=null)return _identity!;
    final raw=await _readSeed();
    final List<int> seed;
    if(raw==null){
      final random=Random.secure();
      seed=List.generate(32,(_)=>random.nextInt(256));
      await _writeSeed(base64Encode(seed));
    }else{
      seed=base64Decode(raw);
      if(seed.length!=32)throw const FormatException('Invalid device identity');
    }
    final pair=await Ed25519().newKeyPairFromSeed(seed);
    final key=await pair.extractPublicKey();
    return _identity=PluginPeerIdentity(pair,key.bytes);
  });
  Future<List<JsonObject>> peers(String plugin,{int offset=0,int? limit})=>_lock.synchronized(()async{
    final entries=(await _pins(plugin)).entries.skip(offset);
    return [for(final e in limit==null?entries:entries.take(limit)){'id':e.key,'name':e.value}];
  });
  Future<bool> trusted(String plugin,String peer)=>_lock.synchronized(()async=>(await _pins(plugin)).containsKey(peer));
  Future<void> remember(String plugin,String peer,String name,bool Function() active)=>_lock.synchronized(()async{
    if(!validId(peer)||!PluginPeerIdentity.validName(name)||!active())throw const PluginException('cancelled');
    final pins=await _pins(plugin);
    if(!active())throw const PluginException('cancelled');
    final old=jsonEncode(pins);
    pins[peer]=name;
    await _writePins(plugin,jsonEncode(pins));
    if(!active()){
      await _writePins(plugin,old);
      throw const PluginException('cancelled');
    }
  });
  Future<void> forget(String plugin,String peer)=>_lock.synchronized(()async{
    if(!validId(peer))throw const PluginException('invalid_argument');
    final pins=await _pins(plugin);
    pins.remove(peer);
    await _writePins(plugin,jsonEncode(pins));
  });
  Future<void> clear(String plugin)=>_lock.synchronized(()=>_writePins(plugin,'{}'));
}
