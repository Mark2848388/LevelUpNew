import 'package:flutter/material.dart';
import '../models/user_model.dart';

class RankBadge extends StatelessWidget {
  final Rank rank;
  final int level;
  final bool compact;
  const RankBadge({super.key,required this.rank,required this.level,this.compact=false});
  String get _asset=>'assets/ranks/${rank.name}.png';
  @override
  Widget build(BuildContext context) {
    if(compact) return Row(mainAxisSize:MainAxisSize.min,children:[
      Image.asset(_asset,width:34,height:34,fit:BoxFit.contain),
      const SizedBox(width:5),
      Text('Lv $level',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold,fontSize:13)),
    ]);
    return Column(mainAxisSize:MainAxisSize.min,children:[
      Image.asset(_asset,width:116,height:116,fit:BoxFit.contain),
      const SizedBox(height:4),
      Text(rank.title,style:const TextStyle(color:Color(0xFFB9A6FF),fontWeight:FontWeight.bold,fontSize:16,letterSpacing:.6)),
      Text('Level $level',style:const TextStyle(color:Colors.white60,fontSize:13)),
    ]);
  }
}
