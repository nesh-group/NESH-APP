import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Entries copied from NESH_ML in index.html
const _ml = <String, String>{
  'VERIFIED': 'പരിശോധിച്ചത്',
  'Settings': 'സെറ്റിംഗ്സ്',
  'Call Support': 'സപ്പോർട്ടിനെ വിളിക്കൂ',
  'Privacy Policy': 'സ്വകാര്യതാ നയം',
  'Rate NESH on Play Store': 'Play Store-ൽ NESH-നെ റേറ്റ് ചെയ്യൂ',
  'Update available — tap to update': 'അപ്ഡേറ്റ് ലഭ്യമാണ് — അപ്ഡേറ്റ് ചെയ്യാൻ ടാപ്പ് ചെയ്യൂ',
  'Logout': 'ലോഗൗട്ട്',
  'Login': 'ലോഗിൻ',
  'Delete Account': 'അക്കൗണ്ട് ഡിലീറ്റ് ചെയ്യുക',
  'What are you looking for?': 'നിങ്ങൾ എന്താണ് തിരയുന്നത്?',
  '📍 Location is off — turn it on to see nearby shops': '📍 ലൊക്കേഷൻ ഓഫാണ് — അടുത്തുള്ള കടകൾ കാണാൻ ഓൺ ചെയ്യൂ',
  'Turn on': 'ഓൺ ചെയ്യൂ',
  'DELIVER TO': 'ഡെലിവറി ചെയ്യേണ്ടത്',
  'Select your location': 'നിങ്ങളുടെ ലൊക്കേഷൻ തിരഞ്ഞെടുക്കൂ',
  'Your Orders': 'നിങ്ങളുടെ ഓർഡറുകൾ',
  'Track live orders & view order history': 'ലൈവ് ഓർഡറുകൾ ട്രാക്ക് ചെയ്യൂ, ഓർഡർ ചരിത്രം കാണൂ',
  'Food': 'ഭക്ഷണം',
  'Order from restaurants near you': 'അടുത്തുള്ള റസ്റ്റോറന്റുകളിൽ നിന്ന് ഓർഡർ ചെയ്യൂ',
  'Groceries': 'പലചരക്ക്',
  'Daily essentials, delivered fast': 'ദൈനംദിന അവശ്യസാധനങ്ങൾ, വേഗത്തിൽ വീട്ടിലെത്തും',
  'Shop products, delivered to you': 'ഉൽപ്പന്നങ്ങൾ വാങ്ങൂ, വീട്ടിലെത്തിക്കും',
  'Taxi': 'ടാക്സി',
  'Book a ride, anywhere you go': 'എവിടെ പോകാനും റൈഡ് ബുക്ക് ചെയ്യൂ',
  'Bus': 'ബസ്',
  'See live bus location & stops': 'ലൈവ് ബസ് ലൊക്കേഷനും സ്റ്റോപ്പുകളും കാണൂ',
  'Login or Sign up': 'ലോഗിൻ അല്ലെങ്കിൽ സൈൻ അപ്പ്',
  'Enter your mobile number to continue with your order.': 'ഓർഡർ തുടരാൻ നിങ്ങളുടെ മൊബൈൽ നമ്പർ നൽകൂ.',
  'Mobile number': 'മൊബൈൽ നമ്പർ',
  'Continue': 'തുടരുക',
  'NEW ORDER TICKET': 'പുതിയ ഓർഡർ ടിക്കറ്റ്',
  'What\'s your name?': 'നിങ്ങളുടെ പേര് എന്താണ്?',
  'Full name': 'മുഴുവൻ പേര്',
  'Search restaurants or cuisine': 'റസ്റ്റോറന്റുകളോ വിഭവങ്ങളോ തിരയൂ',
  'OK': 'ശരി',
  '⚠️ Delete account': '⚠️ അക്കൗണ്ട് ഡിലീറ്റ് ചെയ്യുക',
  'This permanently deletes your account and saved details (name, number, address). This can\'t be undone. Are you sure?': 'ഇത് നിങ്ങളുടെ അക്കൗണ്ടും സേവ് ചെയ്ത വിവരങ്ങളും (പേര്, നമ്പർ, വിലാസം) എന്നെന്നേക്കുമായി ഡിലീറ്റ് ചെയ്യും. ഇത് തിരിച്ചെടുക്കാൻ കഴിയില്ല. ഉറപ്പാണോ?',
  'Account': 'അക്കൗണ്ട്',
  'SETTINGS': 'സെറ്റിംഗ്സ്',
  'MY ACCOUNT': 'എന്റെ അക്കൗണ്ട്',
  'Language': 'ഭാഷ',
  'Edit profile': 'പ്രൊഫൈൽ എഡിറ്റ് ചെയ്യുക',
  'Name': 'പേര്',
  'Email (optional)': 'ഇമെയിൽ (ഓപ്ഷണൽ)',
  'Save': 'സേവ് ചെയ്യുക',
  'Login to manage your account': 'അക്കൗണ്ട് നിയന്ത്രിക്കാൻ ലോഗിൻ ചെയ്യൂ',
  'Please enter your name.': 'നിങ്ങളുടെ പേര് നൽകൂ.',
  'Please enter a valid email address.': 'ശരിയായ ഇമെയിൽ വിലാസം നൽകൂ.',
  'Couldn\'t save — check your connection and try again.': 'സേവ് ചെയ്യാൻ കഴിഞ്ഞില്ല — കണക്ഷൻ പരിശോധിച്ച് വീണ്ടും ശ്രമിക്കൂ.',
  'Profile updated': 'പ്രൊഫൈൽ അപ്ഡേറ്റ് ചെയ്തു',
  'Your details have been saved.': 'നിങ്ങളുടെ വിവരങ്ങൾ സേവ് ചെയ്തു.',
};

class Lang {
  static var ml = false;

  static Future<void> load() async {
    ml = (await SharedPreferences.getInstance()).getString('nesh_lang') == 'ml';
  }

  static Future<void> set(bool value) async {
    ml = value;
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
    await (await SharedPreferences.getInstance()).setString('nesh_lang', value ? 'ml' : 'en');
  }
}

String tr(String s) => Lang.ml ? _ml[s] ?? s : s;

/// Text that follows the chosen language; usable inside const widgets.
class T extends StatelessWidget {
  const T(this.data, {super.key, this.style, this.maxLines, this.textAlign, this.overflow});
  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign? textAlign;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) =>
      Text(tr(data), style: style, maxLines: maxLines, textAlign: textAlign, overflow: overflow);
}
