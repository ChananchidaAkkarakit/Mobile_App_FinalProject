import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mobile_app/feature/student/qrcode_from/Submit_screen.dart';
import '../../student/turn_in/turn_in_screen.dart';

class FormPage extends StatefulWidget {
  final String id;

  const FormPage({Key? key, required this.id}) : super(key: key);

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _studentIdFocusNode = FocusNode();

  String? _selectedSubject;
  late String _teacherName;
  late List<String> _subjectList;

  @override
  void initState() {
    super.initState();
    // focus listener
    _nameFocusNode.addListener(() => setState(() {}));
    _studentIdFocusNode.addListener(() => setState(() {}));

    if (widget.id == '01') {
      _teacherName = 'สมรรถชัย จันทรัตน์';
      _subjectList = [
  'Computer Engineering',
  'Digital Circuit',
  'Embedded System',


];
  } else {
WidgetsBinding.instance.addPostFrameCallback((_) {
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (context) => TurnInScreen(
        errorMessage: 'ไม่พบข้อมูลอาจารย์ในระบบ',
      ),
    ),
  );
});

      _teacherName = 'อาจารย์ไม่ทราบชื่อ';
      _subjectList = [];
    }

    _selectedSubject = null; // ค่าเริ่มต้นเป็น null เพื่อให้แสดง placeholder
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _studentIdFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameController.text.isEmpty || _studentIdController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบถ้วน')));
      return;
    }

    if (_selectedSubject == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('กรุณาเลือกวิชา')));
      return;
    }

showDialog(
  context: context,
  builder: (_) => Dialog(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: Color(0xFF0C3C87), width: 1.5), // กรอบ
    ),
    backgroundColor: Colors.white,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // หัวข้อบน
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Color(0xFFDCE6F7),
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
child: Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Padding(
      padding: EdgeInsets.only(top: 3), // เลื่อน "ยืนยันข้อมูล" ลงนิดนึง
      child: Text(
        'ยืนยันข้อมูล',
        style: GoogleFonts.notoSansThai(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0C3C87),
        ),
      ),
    ),
GestureDetector(
  onTap: () => Navigator.pop(context),
  child: Container(
    width: 35,
    height: 35,
    decoration: BoxDecoration(
      color: Colors.white, // พื้นหลังสีขาว
      shape: BoxShape.circle, // หรือใช้ borderRadius ด้านล่างถ้าต้องการมุมมนแบบสี่เหลี่ยม
      //borderRadius: BorderRadius.circular(8),
      boxShadow: [
        BoxShadow(
          color: const Color(0x42686868),
          blurRadius: 2,
          offset: Offset(0, 2),
        )
      ],
    ),
    child: Icon(
      Icons.close,
      size: 20,
      color: Color(0xFF0C3C87),
    ),
  ),
),

            ],
          ),
        ),

        // เส้นใต้หัวข้อ
        Divider(height: 1,thickness: 1.5, color: Color(0xFF0C3C87)),

        // เนื้อหา
// เนื้อหา
Align(
  alignment: Alignment.centerLeft, // ✅ ชิดซ้ายแน่นอน
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Text(
      'ชื่อ : ${_nameController.text}\n'
      'รหัสนักศึกษา : ${_studentIdController.text}\n'
      'วิชา : $_selectedSubject\n'
      'อาจารย์ : $_teacherName',
      style: GoogleFonts.notoSansThai(
        fontSize: 14,
        color: Colors.black87,
      ),
      textAlign: TextAlign.left,
    ),
  ),
),


        // ปุ่มตกลง
Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: ElevatedButton(
    onPressed: () {
      Navigator.pop(context); // ปิด dialog ก่อน
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SubmitScreen(
            submitted: DateTime.now(),
          ),
        ),
      );
    },
    style: ElevatedButton.styleFrom(
      backgroundColor: Color(0xFF0C3C87),
      minimumSize: Size(70, 35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    child: Text(
      'ตกลง',
      style: GoogleFonts.notoSansThai(color: Colors.white, fontSize: 15),
    ),
  ),
),
      ],
    ),
  ),
);


  }

@override
Widget build(BuildContext context) {
  return GestureDetector(
    onTap: () => FocusScope.of(context).unfocus(), // ซ่อนคีย์บอร์ดเมื่อแตะที่อื่น
    child: Scaffold(
      backgroundColor: const Color(0xFFFFFEF9),
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                    SizedBox(height: 30),
                    Text(
                      'Assignment',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF0C3C87),
                      ),
                    ),
                    SizedBox(height: 20),
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.grey.shade300,
                      child: Icon(Icons.person, size: 40, color: Color(0xFF0C3C87)),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'อาจารย์ $_teacherName',
                      style: GoogleFonts.notoSansThai(
                        fontSize: 16,
                        color: Color(0xFF0C3C87),
                      ),
                    ),
                    SizedBox(height: 32),
                    _buildRoundedInput(
                      'ชื่อ-นามสกุล',
                      _nameController,
                      _nameFocusNode,
                    ),
                    SizedBox(height: 16),
                    _buildRoundedInput(
                      'รหัสนักศึกษา',
                      _studentIdController,
                      _studentIdFocusNode,
                    ),
                    SizedBox(height: 16),
                    _buildSubjectDropdown(),
                    Spacer(), // ดันปุ่มลงล่างสุดของหน้าจอ
                    SizedBox(height: 32),
                    _buildSubmitButton(),
                    SizedBox(height: 24),
                    _buildBackButton(),
                    SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

Widget _buildRoundedInput(
  String hint,
  TextEditingController controller,
  FocusNode focusNode,
) {
  final bool isFocused = focusNode.hasFocus;
  final bool hasText = controller.text.isNotEmpty;

  final Color backgroundColor = (isFocused || hasText)
      ? Color(0xFFFFFEF9)
      : Color(0xFFCBDCEB);

  return SizedBox(
    width: 290,
    height: 50,
    child: TextField(
      controller: controller,
      focusNode: focusNode,
      style: GoogleFonts.notoSansThai(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.notoSansThai(color: Colors.grey.shade700),
        filled: true,
        fillColor: backgroundColor,
        contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: Color(0xFFCBDCEB), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide(color: Color(0xFFCBDCEB), width: 1.5),
        ),
      ),
      onChanged: (_) => setState(() {}),
    ),
  );
}


Widget _buildSubjectDropdown() {
  final bool isSelected = _selectedSubject != null;

  return SizedBox(
    width: 290,
    height: 50,
    child: DropdownButton2<String>(
      isExpanded: true,
      underline: SizedBox(), // ลบเส้นใต้ที่ไม่ต้องการ
      hint: Text(
        'วิชา',
        style: GoogleFonts.notoSansThai(
          color: Colors.grey.shade700,
          fontSize: 14,
        ),
      ),
      value: _selectedSubject,
      onChanged: (value) {
        setState(() {
          _selectedSubject = value;
        });
      },
      items: _subjectList.map((subject) {
        return DropdownMenuItem<String>(
          value: subject,
          child: Text(subject, style: GoogleFonts.inter(fontSize: 14)),
        );
      }).toList(),
      buttonStyleData: ButtonStyleData(
        height: 50,
        padding: EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: isSelected ? Color(0xFFFFFEF9) : Color(0xFFCBDCEB),
          borderRadius: BorderRadius.all(Radius.circular(30)),
          border: Border.all(
            color: Color(0xFFCBDCEB),
            width: 1.5,
          ),
        ),
      ),
      dropdownStyleData: DropdownStyleData(
        maxHeight: 150,
        offset: const Offset(0, -10),
        decoration: BoxDecoration(
          color: const Color(0xFFCBDCEB),
          borderRadius: BorderRadius.circular(20),
        ),
        scrollbarTheme: ScrollbarThemeData(
          thumbColor: MaterialStatePropertyAll(
              Color.fromARGB(255, 255, 255, 255).withOpacity(0.5)),
          radius: Radius.circular(10),
          thickness: MaterialStatePropertyAll(5),
        ),
      ),
      iconStyleData: const IconStyleData(
        icon: Icon(Icons.arrow_drop_down),
        iconSize: 24,
      ),
    ),
  );
}
  Widget _buildSubmitButton() {
    return ElevatedButton(
      onPressed: _submit,
      style: ElevatedButton.styleFrom(
        backgroundColor: Color(0xFF0C3C87),
        minimumSize: Size(290, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),

      child: Text(
        'ยืนยัน',
        style: GoogleFonts.notoSansThai(
          fontSize: 16,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

Widget _buildBackButton() {
  return SizedBox(
    width: double.infinity,
    height: 40,
    child: ElevatedButton(
      onPressed: () {
        Navigator.pop(context);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFCBDCEB),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16), // ให้เนื้อหาภายในมีระยะ
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: [
            Transform.rotate(
              angle: 3.1416,
              child: SvgPicture.asset(
                'assets/icons/arrow_filled.svg',
                width: 16,
                height: 32,
                color: const Color(0xFF133E87),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Back',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF133E87),
              ),
            ),
          ],
        ),
      ),
      
    ),
  );
}


}
