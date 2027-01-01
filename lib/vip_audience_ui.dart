import 'package:flutter/material.dart';

/// Bounded/loaded collections use a single scroll area, stable child keys,
/// and lazily build only the viewport plus Flutter's normal cache extent.
class VipAudienceLazyList<T> extends StatelessWidget {
  final List<T> items;
  final String Function(T) idOf;
  final Widget Function(BuildContext,T) itemBuilder;
  final Widget? header,footer;
  final EdgeInsets padding;
  const VipAudienceLazyList({super.key,required this.items,required this.idOf,
    required this.itemBuilder,this.header,this.footer,this.padding=const EdgeInsets.all(12)});
  @override Widget build(BuildContext context) {
    final rows=List<T>.of(items,growable:false);
    final offset=header==null?0:1;
    final indexByKey=<Key,int>{for(var i=0;i<rows.length;i++)ValueKey<String>('item:${idOf(rows[i])}'):i+offset};
    if(header!=null)indexByKey[const ValueKey<String>('header')]=0;
    if(footer!=null)indexByKey[const ValueKey<String>('footer')]=offset+rows.length;
    return Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
      child:ListView.builder(
        padding:padding,keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount:offset+rows.length+(footer==null?0:1),
        findChildIndexCallback:(key)=>indexByKey[key],
        itemBuilder:(context,index){
          if(header!=null&&index==0)return KeyedSubtree(key:const ValueKey<String>('header'),child:header!);
          if(index==offset+rows.length)return KeyedSubtree(key:const ValueKey<String>('footer'),child:footer!);
          final item=rows[index-offset];
          return KeyedSubtree(key:ValueKey<String>('item:${idOf(item)}'),child:itemBuilder(context,item));
        },
      ),
    ));
  }
}

/// The preview builder is not invoked until a reviewer explicitly opens it.
/// Closing or unmounting removes the protected content listener.
class VipDeferredModerationPreview extends StatefulWidget {
  final WidgetBuilder previewBuilder;
  final bool busy;
  const VipDeferredModerationPreview({super.key,required this.previewBuilder,this.busy=false});
  @override State<VipDeferredModerationPreview> createState()=>_VipDeferredModerationPreviewState();
}
class _VipDeferredModerationPreviewState extends State<VipDeferredModerationPreview> {
  bool expanded=false;
  @override Widget build(BuildContext context)=>Column(
    crossAxisAlignment:CrossAxisAlignment.stretch,
    children:[
      OutlinedButton.icon(onPressed:widget.busy?null:()=>setState(()=>expanded=!expanded),
        icon:Icon(expanded?Icons.expand_less:Icons.visibility_outlined),
        label:Text(expanded?'إخفاء المعاينة':'معاينة المحتوى')),
      if(expanded) Padding(padding:const EdgeInsets.symmetric(vertical:8),child:widget.previewBuilder(context)),
    ],
  );
}
