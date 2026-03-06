import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/screen/wa_home_screen.dart';
import 'package:wallet_flutter/screen/wa_my_profile_screen.dart';
import 'package:wallet_flutter/screen/wa_qr_scanner_screen.dart';
import 'package:wallet_flutter/screen/wa_statistics_screen.dart';
import 'package:wallet_flutter/screen/wa_wallet_screen.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';

class WADashboardScreen extends StatefulWidget {
  static String tag = '/WADashboardScreen';

  const WADashboardScreen({Key? key}) : super(key: key);

  @override
  WADashboardScreenState createState() => WADashboardScreenState();
}

class WADashboardScreenState extends State<WADashboardScreen> {
  int _selectedIndex = 0;
  final _pages = <Widget>[
    const WAHomeScreen(),
    const WAStatisticScreen(),
    const WAWalletScreen(),
    const WAMyProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    //
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages.elementAt(_selectedIndex),
      floatingActionButtonLocation:
          FloatingActionButtonLocation.miniCenterDocked,
      floatingActionButton: Padding(
        padding: const EdgeInsets.all(6.0),
        child: FloatingActionButton(
          backgroundColor: waPrimaryColor,
          child: const Icon(Icons.qr_code_scanner_sharp, color: Colors.white),
          onPressed: () {
            push(const WAQrScannerScreen());
          },
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        clipBehavior: Clip.antiAlias,
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: waPrimaryColor,
          unselectedItemColor: Colors.grey,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.date_range), label: 'Statistics'),
            BottomNavigationBarItem(
                icon: Icon(Icons.wallet_giftcard), label: 'Wallet'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
