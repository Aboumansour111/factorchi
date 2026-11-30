import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' show NumberFormat, DateFormat;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

const teal=Color(0xFF087F8C), navy=Color(0xFF172B4D), bg=Color(0xFFF3F7FA);
String money(num n)=>NumberFormat('#,##0','en_US').format(n);
String fa(String s)=>s.replaceAll('0','۰').replaceAll('1','۱').replaceAll('2','۲').replaceAll('3','۳').replaceAll('4','۴').replaceAll('5','۵').replaceAll('6','۶').replaceAll('7','۷').replaceAll('8','۸').replaceAll('9','۹');

class Customer { String name,phone; Customer(this.name,this.phone); Map toJson()=>{'name':name,'phone':phone}; factory Customer.from(Map j)=>Customer(j['name'],j['phone']??''); }
class Product { String name,unit; int price; Product(this.name,this.price,this.unit); Map toJson()=>{'name':name,'price':price,'unit':unit}; factory Product.from(Map j)=>Product(j['name'],j['price'],j['unit']??'عدد'); }
class Line { String name,unit; int price,qty; Line(this.name,this.price,this.qty,this.unit); int get total=>price*qty; Map toJson()=>{'name':name,'price':price,'qty':qty,'unit':unit}; factory Line.from(Map j)=>Line(j['name'],j['price'],j['qty'],j['unit']??'عدد'); }
class Invoice { String id,customer,date,note; int discount; List<Line> lines; Invoice(this.id,this.customer,this.date,this.discount,this.note,this.lines); int get subtotal=>lines.fold(0,(a,b)=>a+b.total); int get total=>(subtotal-discount).clamp(0,subtotal); Map toJson()=>{'id':id,'customer':customer,'date':date,'discount':discount,'note':note,'lines':lines.map((e)=>e.toJson()).toList()}; factory Invoice.from(Map j)=>Invoice(j['id'],j['customer'],j['date'],j['discount']??0,j['note']??'',(j['lines'] as List).map((e)=>Line.from(e)).toList()); }

Future<void> main() async { WidgetsFlutterBinding.ensureInitialized(); runApp(const FactorchiApp()); }
class FactorchiApp extends StatelessWidget { const FactorchiApp({super.key}); @override Widget build(BuildContext context)=>MaterialApp(title:'فاکتورچی',debugShowCheckedModeBanner:false,locale:const Locale('fa'),supportedLocales:const [Locale('fa')],localizationsDelegates:GlobalMaterialLocalizations.delegates,theme:ThemeData(useMaterial3:true,colorScheme:ColorScheme.fromSeed(seedColor:teal),scaffoldBackgroundColor:bg,appBarTheme:const AppBarTheme(backgroundColor:bg,foregroundColor:navy,elevation:0),cardTheme:CardThemeData(color:Colors.white,elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16)))),home:const Directionality(textDirection:TextDirection.rtl,child:Home())); }
class Home extends StatefulWidget { const Home({super.key}); @override State<Home> createState()=>_HomeState(); }
class _HomeState extends State<Home> {
 final cs=<Customer>[], ps=<Product>[], invs=<Invoice>[]; int tab=0; bool ready=false;
 @override void initState(){super.initState();load();}
 Future<void> load() async {final p=await SharedPreferences.getInstance();try{cs.addAll((jsonDecode(p.getString('c')??'[]') as List).map((e)=>Customer.from(e)));ps.addAll((jsonDecode(p.getString('p')??'[]') as List).map((e)=>Product.from(e)));invs.addAll((jsonDecode(p.getString('i')??'[]') as List).map((e)=>Invoice.from(e)));}catch(_){} if(mounted)setState(()=>ready=true);}
 Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString('c',jsonEncode(cs.map((e)=>e.toJson()).toList()));await p.setString('p',jsonEncode(ps.map((e)=>e.toJson()).toList()));await p.setString('i',jsonEncode(invs.map((e)=>e.toJson()).toList()));}
 void msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));
 @override Widget build(BuildContext context){final pages=[dashboard(),customersPage(),productsPage(),invoicesPage()];return Scaffold(body:SafeArea(child:!ready?const Center(child:CircularProgressIndicator()):Column(children:[Padding(padding:const EdgeInsets.all(18),child:Row(children:[Container(width:46,height:46,decoration:BoxDecoration(color:teal,borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.receipt_long,color:Colors.white)),const SizedBox(width:12),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('فاکتورچی',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:navy)),Text('مدیریت ساده و حرفه‌ای فاکتورها',style:TextStyle(color:Colors.blueGrey,fontSize:12))]))])),Expanded(child:pages[tab])])),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'خانه'),NavigationDestination(icon:Icon(Icons.people_outline),label:'مشتریان'),NavigationDestination(icon:Icon(Icons.inventory_2_outlined),label:'کالاها'),NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'فاکتورها')]));}
 Widget dashboard(){final sum=invs.fold<int>(0,(s,i)=>s+i.total);return ListView(padding:const EdgeInsets.all(18),children:[Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[navy,teal]),borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('خلاصه کسب‌وکار',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),Text('${fa(money(sum))} تومان',style:const TextStyle(color:Colors.white,fontSize:26,fontWeight:FontWeight.bold)),const Text('مجموع فاکتورهای ثبت‌شده',style:TextStyle(color:Colors.white70)),const SizedBox(height:18),Row(children:[metric('فاکتور',invs.length),metric('مشتری',cs.length),metric('کالا / خدمت',ps.length)])])),const SizedBox(height:16),Row(children:[Expanded(child:OutlinedButton.icon(onPressed:()=>customerDialog(),icon:const Icon(Icons.person_add),label:const Text('ثبت مشتری'))),const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:()=>productDialog(),icon:const Icon(Icons.add_box),label:const Text('ثبت کالا')))]),const SizedBox(height:8),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:createInvoice,icon:const Icon(Icons.add),label:const Text('صدور فاکتور جدید'),style:FilledButton.styleFrom(backgroundColor:teal,padding:const EdgeInsets.all(15)))),const SizedBox(height:20),const Text('آخرین فاکتورها',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold,color:navy)),...invs.reversed.take(3).map(invoiceTile)]);}
 Widget metric(String s,int n)=>Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(fa('$n'),style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)),Text(s,style:const TextStyle(color:Colors.white70,fontSize:11))]));
 Widget empty(String s)=>Center(child:Padding(padding:const EdgeInsets.all(30),child:Text(s,style:const TextStyle(color:Colors.blueGrey))));
 Widget customersPage()=>Scaffold(backgroundColor:Colors.transparent,floatingActionButton:FloatingActionButton.extended(onPressed:()=>customerDialog(),backgroundColor:teal,foregroundColor:Colors.white,icon:const Icon(Icons.add),label:const Text('مشتری جدید')),body:cs.isEmpty?empty('هنوز مشتری‌ای ثبت نشده است'):ListView(padding:const EdgeInsets.all(12),children:cs.map((c)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(c.name),subtitle:Text(c.phone),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>cs.remove(c));save();})))) .toList()));
 Widget productsPage()=>Scaffold(backgroundColor:Colors.transparent,floatingActionButton:FloatingActionButton.extended(onPressed:()=>productDialog(),backgroundColor:teal,foregroundColor:Colors.white,icon:const Icon(Icons.add),label:const Text('کالای جدید')),body:ps.isEmpty?empty('هنوز کالا یا خدمتی ثبت نشده است'):ListView(padding:const EdgeInsets.all(12),children:ps.map((p)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.inventory_2)),title:Text(p.name),subtitle:Text('${fa(money(p.price))} تومان • ${p.unit}'),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>ps.remove(p));save();})))) .toList()));
 Widget invoicesPage()=>invs.isEmpty?empty('هنوز فاکتوری صادر نشده است'):ListView(padding:const EdgeInsets.all(12),children:invs.reversed.map(invoiceTile).toList());
 Widget invoiceTile(Invoice i)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.receipt,color:teal)),title:Text('فاکتور ${fa(i.id)} • ${i.customer}'),subtitle:Text('${i.date} | ${fa(money(i.total))} تومان'),trailing:IconButton(icon:const Icon(Icons.picture_as_pdf,color:teal),onPressed:()=>printInvoice(i))));
 Future<void> customerDialog() async {final n=TextEditingController(),p=TextEditingController();await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('ثبت مشتری'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'نام مشتری *')),TextField(controller:p,decoration:const InputDecoration(labelText:'شماره تماس'))]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('لغو')),FilledButton(onPressed:(){if(n.text.trim().isEmpty)return;setState(()=>cs.add(Customer(n.text.trim(),p.text.trim())));save();Navigator.pop(d);},child:const Text('ذخیره'))]));}
 Future<void> productDialog() async {final n=TextEditingController(),p=TextEditingController(),u=TextEditingController(text:'عدد');await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('ثبت کالا / خدمت'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:n,decoration:const InputDecoration(labelText:'نام کالا یا خدمت')),TextField(controller:p,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'قیمت واحد (تومان)')),TextField(controller:u,decoration:const InputDecoration(labelText:'واحد'))]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('لغو')),FilledButton(onPressed:(){final price=int.tryParse(p.text.replaceAll(',',''));if(n.text.trim().isEmpty||price==null||price<0)return;setState(()=>ps.add(Product(n.text.trim(),price,u.text.trim().isEmpty?'عدد':u.text.trim())));save();Navigator.pop(d);},child:const Text('ذخیره'))]));}
 Future<void> createInvoice() async {if(cs.isEmpty||ps.isEmpty){msg('ابتدا حداقل یک مشتری و یک کالا ثبت کنید');return;}Customer customer=cs.first;final lines=<Line>[];final disc=TextEditingController(text:'0'),note=TextEditingController();await showDialog(context:context,builder:(d)=>StatefulBuilder(builder:(d,refresh)=>AlertDialog(title:const Text('صدور فاکتور'),content:SizedBox(width:400,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<Customer>(value:customer,decoration:const InputDecoration(labelText:'مشتری'),items:cs.map((c)=>DropdownMenuItem(value:c,child:Text(c.name))).toList(),onChanged:(v){if(v!=null)refresh(()=>customer=v);}),...lines.asMap().entries.map((e)=>ListTile(title:Text(e.value.name),subtitle:Text('${e.value.qty} × ${money(e.value.price)}'),trailing:IconButton(onPressed:()=>refresh(()=>lines.removeAt(e.key)),icon:const Icon(Icons.close)))),OutlinedButton.icon(onPressed:()async{Product product=ps.first;final q=TextEditingController(text:'1');final ok=await showDialog<bool>(context:d,builder:(x)=>AlertDialog(title:const Text('افزودن قلم'),content:Column(mainAxisSize:MainAxisSize.min,children:[DropdownButtonFormField<Product>(value:product,items:ps.map((p)=>DropdownMenuItem(value:p,child:Text(p.name))).toList(),onChanged:(v){if(v!=null)product=v;}),TextField(controller:q,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'تعداد'))]),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('لغو')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('افزودن'))]));final qty=int.tryParse(q.text)??0;if(ok==true&&qty>0)refresh(()=>lines.add(Line(product.name,product.price,qty,product.unit)));},icon:const Icon(Icons.add),label:const Text('افزودن کالا')),TextField(controller:disc,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'تخفیف (تومان)')),TextField(controller:note,decoration:const InputDecoration(labelText:'توضیحات'))]))),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('لغو')),FilledButton(onPressed:(){if(lines.isEmpty){msg('یک قلم به فاکتور اضافه کنید');return;}final subtotal=lines.fold<int>(0,(s,l)=>s+l.total);final discount=(int.tryParse(disc.text)??0).clamp(0,subtotal);final invoice=Invoice((invs.length+1).toString().padLeft(4,'0'),customer.name,DateFormat('yyyy/MM/dd').format(DateTime.now()),discount,note.text,List.of(lines));setState(()=>invs.add(invoice));save();Navigator.pop(d);msg('فاکتور ثبت شد');},child:const Text('ثبت فاکتور'))]));}
 Future<void> printInvoice(Invoice i) async {try{final doc=pw.Document();final font=await PdfGoogleFonts.notoSansArabicRegular();final bold=await PdfGoogleFonts.notoSansArabicBold();doc.addPage(pw.Page(pageFormat:PdfPageFormat.a4,theme:pw.ThemeData.withFont(base:font,bold:bold),build:(ctx)=>pw.Directionality(textDirection:pw.TextDirection.rtl,child:pw.Column(crossAxisAlignment:pw.CrossAxisAlignment.stretch,children:[pw.Text('فاکتور فروش',style:pw.TextStyle(font:bold,fontSize:22)),pw.SizedBox(height:12),pw.Text('شماره فاکتور: ${i.id}'),pw.Text('تاریخ: ${i.date}'),pw.Text('مشتری: ${i.customer}'),pw.Divider(),pw.Table(border:pw.TableBorder.all(color:PdfColors.grey400),children:[[ 'شرح کالا / خدمت','تعداد','قیمت واحد','مبلغ کل'].map((s)=>pw.Padding(padding:const pw.EdgeInsets.all(7),child:pw.Text(s,style:pw.TextStyle(font:bold)))).toList(),...i.lines.map((l)=>[l.name,l.qty.toString(),money(l.price),money(l.total)].map((s)=>pw.Padding(padding:const pw.EdgeInsets.all(7),child:pw.Text(s))).toList())]),pw.SizedBox(height:16),pw.Text('جمع جزء: ${money(i.subtotal)} تومان'),pw.Text('تخفیف: ${money(i.discount)} تومان'),pw.Text('مبلغ نهایی: ${money(i.total)} تومان',style:pw.TextStyle(font:bold,fontSize:16)),if(i.note.isNotEmpty)pw.Text('توضیحات: ${i.note}'),pw.Spacer(),pw.Center(child:pw.Text('با تشکر از اعتماد شما'))])));await Printing.layoutPdf(onLayout:(_)=>doc.save(),name:'factorchi-${i.id}.pdf');}catch(e){msg('خطا در ساخت PDF: $e');}}
}  Future<void> createInvoice() async {
    if (cs.isEmpty || ps.isEmpty) {
      msg('ابتدا حداقل یک مشتری و یک کالا ثبت کنید');
      return;
    }
    Customer customer = cs.first;
    final lines = <Line>[];
    final disc = TextEditingController(text: '0');
    final note = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          title: const Text('صدور فاکتور'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Customer>(
                    initialValue: customer,
                    decoration: const InputDecoration(labelText: 'مشتری'),
                    items: cs.map((c) => DropdownMenuItem<Customer>(
                      value: c, child: Text(c.name),
                    )).toList(),
                    onChanged: (v) {
                      if (v != null) refresh(() => customer = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  ...lines.asMap().entries.map((entry) => ListTile(
                    title: Text(entry.value.name),
                    subtitle: Text('${entry.value.qty} × ${money(entry.value.price)}'),
                    trailing: IconButton(
                      onPressed: () => refresh(() => lines.removeAt(entry.key)),
                      icon: const Icon(Icons.close),
                    ),
                  )),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Product selectedProduct = ps.first;
                      final quantity = TextEditingController(text: '1');
                      final accepted = await showDialog<bool>(
                        context: dialogContext,
                        builder: (productContext) => StatefulBuilder(
                          builder: (productContext, updateProduct) => AlertDialog(
                            title: const Text('افزودن قلم'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButtonFormField<Product>(
                                  initialValue: selectedProduct,
                                  items: ps.map((p) => DropdownMenuItem<Product>(
                                    value: p, child: Text(p.name),
                                  )).toList(),
                                  onChanged: (v) {
                                    if (v != null) updateProduct(() => selectedProduct = v);
                                  },
                                ),
                                TextField(
                                  controller: quantity,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(labelText: 'تعداد'),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(productContext, false),
                                child: const Text('لغو'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(productContext, true),
                                child: const Text('افزودن'),
                              ),
                            ],
                          ),
                        ),
                      );
                      final qty = int.tryParse(quantity.text) ?? 0;
                      if (accepted == true && qty > 0) {
                        refresh(() => lines.add(Line(
                          selectedProduct.name, selectedProduct.price,
                          qty, selectedProduct.unit,
                        )));
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن کالا'),
                  ),
                  TextField(
                    controller: disc,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'تخفیف (تومان)'),
                  ),
                  TextField(
                    controller: note,
                    decoration: const InputDecoration(labelText: 'توضیحات'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () {
                if (lines.isEmpty) {
                  msg('یک قلم به فاکتور اضافه کنید');
                  return;
                }
                final subtotal = lines.fold<int>(0, (sum, line) => sum + line.total);
                final discount = (int.tryParse(disc.text) ?? 0).clamp(0, subtotal);
                final invoice = Invoice(
                  (invs.length + 1).toString().padLeft(4, '0'),
                  customer.name,
                  DateFormat('yyyy/MM/dd').format(DateTime.now()),
                  discount,
                  note.text,
                  List<Line>.from(lines),
                );
                setState(() => invs.add(invoice));
                save();
                Navigator.pop(dialogContext);
                msg('فاکتور ثبت شد');
              },
              child: const Text('ثبت فاکتور'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> printInvoice(Invoice invoice) async {
    try {
      final document = pw.Document();
      final font = await PdfGoogleFonts.notoSansArabicRegular();
      final boldFont = await PdfGoogleFonts.notoSansArabicBold();
      final headerCells = <String>['شرح کالا / خدمت', 'تعداد', 'قیمت واحد', 'مبلغ کل'];
      final rows = <pw.TableRow>[
        pw.TableRow(
          children: headerCells.map((value) => pw.Padding(
            padding: const pw.EdgeInsets.all(7),
            child: pw.Text(value, style: pw.TextStyle(font: boldFont)),
          )).toList(),
        ),
        ...invoice.lines.map((line) => pw.TableRow(
          children: <String>[
            line.name, line.qty.toString(), money(line.price), money(line.total),
          ].map((value) => pw.Padding(
            padding: const pw.EdgeInsets.all(7),
            child: pw.Text(value),
          )).toList(),
        )),
      ];
      document.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: boldFont),
        build: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text('فاکتور فروش', style: pw.TextStyle(font: boldFont, fontSize: 22)),
              pw.SizedBox(height: 12),
              pw.Text('شماره فاکتور: ${invoice.id}'),
              pw.Text('تاریخ: ${invoice.date}'),
              pw.Text('مشتری: ${invoice.customer}'),
              pw.Divider(),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey400),
                children: rows,
              ),
              pw.SizedBox(height: 16),
              pw.Text('جمع جزء: ${money(invoice.subtotal)} تومان'),
              pw.Text('تخفیف: ${money(invoice.discount)} تومان'),
              pw.Text(
                'مبلغ نهایی: ${money(invoice.total)} تومان',
                style: pw.TextStyle(font: boldFont, fontSize: 16),
              ),
              if (invoice.note.isNotEmpty) pw.Text('توضیحات: ${invoice.note}'),
              pw.Spacer(),
              pw.Center(child: pw.Text('با تشکر از اعتماد شما')),
            ],
          ),
        ),
      ));
      await Printing.layoutPdf(
        onLayout: (_) => document.save(),
        name: 'factorchi-${invoice.id}.pdf',
      );
    } catch (error) {
      msg('خطا در ساخت PDF: $error');
    }
  }
}
