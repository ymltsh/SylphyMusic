import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart' as digest;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:synchronized/synchronized.dart';
import 'plugin_host.dart';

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

class _TrustRecord {
  _TrustRecord(this.seed,this.peers);
  final List<int> seed;
  final Map<String,String> peers;
  String encode()=>jsonEncode({'seed':base64Encode(seed),'peers':peers});
}

/// Per-plugin identity and pins. Secure storage only, never guest storage or
/// configuration migration. Invalid/unavailable storage fails closed.
class PluginPeerTrust {
  PluginPeerTrust({Future<String?> Function(String)? read,
    Future<void> Function(String,String?)? write})
    : _read=read??_secureRead,_write=write??_secureWrite;
  static const _storage=FlutterSecureStorage();
  static String _key(String plugin)=>'plugins.peer-trust.v1.$plugin';
  static Future<String?> _secureRead(String plugin)=>_storage.read(key:_key(plugin));
  static Future<void> _secureWrite(String plugin,String? value)=>value==null
    ? _storage.delete(key:_key(plugin)):_storage.write(key:_key(plugin),value:value);
  final Future<String?> Function(String) _read;
  final Future<void> Function(String,String?) _write;
  final _lock=Lock();
  static const maxPeers=16;
  static bool validId(Object? id)=>id is String && RegExp(r'^[a-f0-9]{64}$').hasMatch(id);

  Future<_TrustRecord> _load(String plugin,{bool create=false})async{
    final raw=await _read(plugin);
    if(raw==null){
      if(!create)throw const PluginException('peer_identity_unavailable');
      final random=Random.secure();
      final record=_TrustRecord(List.generate(32,(_)=>random.nextInt(256)),{});
      await _write(plugin,record.encode());
      return record;
    }
    final value=jsonDecode(raw);
    if(value is! Map || value['seed'] is! String || value['peers'] is! Map)throw const FormatException('Invalid peer record');
    final seed=base64Decode(value['seed'] as String);
    final peers=value['peers'] as Map;
    if(seed.length!=32 || peers.length>maxPeers || peers.entries.any((e)=>!validId(e.key)||!PluginPeerIdentity.validName(e.value)))throw const FormatException('Invalid peer record');
    return _TrustRecord(seed,Map<String,String>.from(peers));
  }
  Future<PluginPeerIdentity> identity(String plugin)=>_lock.synchronized(()async{
    final record=await _load(plugin,create:true);
    final pair=await Ed25519().newKeyPairFromSeed(record.seed);
    final key=await pair.extractPublicKey();
    return PluginPeerIdentity(pair,key.bytes);
  });
  Future<List<JsonObject>> peers(String plugin)=>_lock.synchronized(()async{
    if(await _read(plugin)==null)return <JsonObject>[];
    final record=await _load(plugin);
    return [for(final e in record.peers.entries){'id':e.key,'name':e.value}];
  });
  Future<bool> trusted(String plugin,String peer)=>_lock.synchronized(()async{
    if(await _read(plugin)==null)return false;
    return (await _load(plugin)).peers.containsKey(peer);
  });
  Future<void> remember(String plugin,String peer,String name,bool Function() active)=>_lock.synchronized(()async{
    if(!validId(peer) || !PluginPeerIdentity.validName(name) || !active())throw const PluginException('cancelled');
    final record=await _load(plugin);
    if(!active())throw const PluginException('cancelled');
    if(!record.peers.containsKey(peer) && record.peers.length>=maxPeers)throw const PluginException('peer_limit');
    final old=record.encode();
    record.peers[peer]=name;
    await _write(plugin,record.encode());
    if(!active()){
      await _write(plugin,old);
      throw const PluginException('cancelled');
    }
  });
  Future<void> forget(String plugin,String peer)=>_lock.synchronized(()async{
    if(!validId(peer))throw const PluginException('invalid_argument');
    if(await _read(plugin)==null)return;
    final record=await _load(plugin);
    record.peers.remove(peer);
    await _write(plugin,record.encode());
  });
  Future<void> clear(String plugin)=>_lock.synchronized(()=>_write(plugin,null));
}
