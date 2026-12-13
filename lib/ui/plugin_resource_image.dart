import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../plugins/plugin_service.dart';
import '../plugins/plugin_ui_tree.dart';

/// No URL fetching, animation or shared image cache. Decode one bounded
/// snapshot and release it with the surface.
class PluginResourceImage extends StatefulWidget {
  const PluginResourceImage({super.key,required this.service,required this.pluginId,required this.session,required this.node});
  final PluginService service;
  final String pluginId;
  final Object session;
  final PluginUiNode node;
  @override
  State<PluginResourceImage> createState()=>_PluginResourceImageState();
}
class _PluginResourceImageState extends State<PluginResourceImage>{
  static int _activeDecodes=0;
  static int _liveImages=0;
  ui.Image? _image;
  void _release(){if(_image!=null){_image!.dispose();_image=null;_liveImages--;}}
  int _generation=0;
  bool _decoding=false,_pending=false;
  @override
  void initState(){super.initState();_load();}
  @override
  void didUpdateWidget(covariant PluginResourceImage oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.node.props['resource']!=widget.node.props['resource'] ||
      !identical(oldWidget.session,widget.session)||oldWidget.pluginId!=widget.pluginId ||
      !identical(oldWidget.service,widget.service)){
      _generation++;_release();_load();
    }
  }
  bool _current(int generation)=>mounted && generation==_generation &&
      identical(widget.service.uiSession(widget.pluginId),widget.session);
  bool _supported(Uint8List bytes){
    final png=bytes.length>=8 && bytes[0]==137 && bytes[1]==80 && bytes[2]==78 && bytes[3]==71 &&
        bytes[4]==13 && bytes[5]==10 && bytes[6]==26 && bytes[7]==10;
    final jpeg=bytes.length>=3 && bytes[0]==255 && bytes[1]==216 && bytes[2]==255;
    final webp=bytes.length>=12 && String.fromCharCodes(bytes.take(4))=='RIFF' &&
        String.fromCharCodes(bytes.sublist(8,12))=='WEBP';
    return png||jpeg||webp;
  }
  Future<void> _load()async{
    if(_decoding){_pending=true;return;}
    // Bound native decoded memory across all plugin surfaces. Excess images
    // remain placeholders; no global waiting queue or cache.
    if(_activeDecodes>=4 || _liveImages>=24)return;
    _activeDecodes++;
    _decoding=true;
    final generation=++_generation;
    ui.ImmutableBuffer? buffer;ui.ImageDescriptor? descriptor;ui.Codec? codec;ui.Image? decoded;
    try{
      final bytes=await widget.service.uiImage(widget.pluginId,widget.session,widget.node.props['resource'] as String);
      if(bytes==null||!_supported(bytes))return;
      buffer=await ui.ImmutableBuffer.fromUint8List(bytes);
      if(!_current(generation))return;
      descriptor=await ui.ImageDescriptor.encoded(buffer);
      if(!_current(generation) || descriptor.width>4096 || descriptor.height>4096 ||
          descriptor.width*descriptor.height>4*1024*1024)return;
      final scale=(512/(descriptor.width>descriptor.height?descriptor.width:descriptor.height)).clamp(0.0,1.0);
      codec=await descriptor.instantiateCodec(targetWidth:(descriptor.width*scale).round().clamp(1,512).toInt(),
        targetHeight:(descriptor.height*scale).round().clamp(1,512).toInt());
      if(!_current(generation))return;
      decoded=(await codec.getNextFrame()).image;
      if(!_current(generation))return;
      if(_liveImages>=24)return;
      setState((){_release();_image=decoded;decoded=null;_liveImages++;});
    }catch(_){/* Unavailable image is an empty placeholder. */}
    finally{decoded?.dispose();codec?.dispose();descriptor?.dispose();buffer?.dispose();_activeDecodes--;_decoding=false;
      if(mounted&&_pending){_pending=false;_load();}}
  }
  @override
  void dispose(){_generation++;_release();super.dispose();}
  @override
  Widget build(BuildContext context){
    final p=widget.node.props;
    return SizedBox(width:p['width'] as double,height:p['height'] as double,
      child:Semantics(label:p['label'] as String?,image:true,
        child:_image==null?const Icon(Icons.image_outlined):RawImage(image:_image,
          fit:p['fit']=='cover'?BoxFit.cover:BoxFit.contain)));
  }
}
