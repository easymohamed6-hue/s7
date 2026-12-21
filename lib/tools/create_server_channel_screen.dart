import 'package:material_ui/material_ui.dart';

import '../widgets/tcord_logo_mark.dart';

class CreateServerChannelScreen extends StatefulWidget {
  const CreateServerChannelScreen({super.key});

  @override
  State<CreateServerChannelScreen> createState() =>
      _CreateServerChannelScreenState();
}

class _CreateServerChannelScreenState extends State<CreateServerChannelScreen> {
  static const _background = Color(0xFF090909);
  static const _red = Color(0xFFEF4444);

  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _showConnectionNotice() async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1113),
        title: const Text(
          'الربط غير متاح',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: Color(0xFFFFE5E8)),
        ),
        content: const Text(
          'لم يتم إنشاء أي روم. هذه واجهة فقط، ولا يوجد اتصال آمن بخادم Discord في المشروع حتى الآن.',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: Color(0xFFD8C9CC), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'حسنًا',
              style: TextStyle(color: Color(0xFFFF777F)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF171113),
        foregroundColor: const Color(0xFFFFE5E8),
        centerTitle: true,
        title: const TCordLogoMark(
          key: ValueKey<String>('create-channel-screen-logo'),
          markKey: ValueKey<String>('create-channel-screen-logo-mark'),
          width: 70,
          height: 48,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF211216),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF71303A)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFFFF777F),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'إنشاء روم واحد في كل مرة. الربط بخادم Discord غير مفعّل حاليًا؛ لن يُطلب منك توكن البوت.',
                          style: TextStyle(
                            color: Color(0xFFE2C9CD),
                            height: 1.5,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'اسم الروم',
                  style: TextStyle(
                    color: Color(0xFFFFE5E8),
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 9),
                TextField(
                  key: const ValueKey<String>('channel-name-field'),
                  controller: _nameController,
                  maxLength: 100,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'مثال: announcements',
                    hintStyle: const TextStyle(color: Color(0xFF83777A)),
                    filled: true,
                    fillColor: const Color(0xFF151214),
                    counterStyle: const TextStyle(color: Color(0xFF83777A)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Color(0xFF453035)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Color(0xFF453035)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _red, width: 1.4),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                const Text(
                  'سيتم طلب التأكيد قبل تنفيذ أي عملية عند تفعيل الربط.',
                  style: TextStyle(color: Color(0xFF9D8F92), fontSize: 12),
                ),
                const SizedBox(height: 25),
                FilledButton.icon(
                  key: const ValueKey<String>('create-channel-button'),
                  onPressed: _nameController.text.trim().isEmpty
                      ? null
                      : _showConnectionNotice,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9D2939),
                    disabledBackgroundColor: const Color(0xFF38272A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'إنشاء روم',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
