import 'package:nb_utils/nb_utils.dart';
import 'package:url_launcher/url_launcher.dart' as url_launcher;

const purchaseURL =
    "https://codecanyon.net/item/prokit-flutter-app-ui-design-templete-kit/25787190";

Future<void> launchUrl(String url, {bool forceWebView = false}) async {
  if (await url_launcher.canLaunchUrl(Uri.parse(url))) {
    await url_launcher.launchUrl(Uri.parse(url), mode: url_launcher.LaunchMode.platformDefault);
  } else {
    toast('Could not launch $url');
  }
}

const baseUrl =
    'https://ls-shaho.com/api/customer_app_api.php'; // Updated to use production or local as needed
const registerAction = 'register';
const loginAction = 'login';
