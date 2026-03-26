import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';

class TermsAndConditionScreen extends StatelessWidget {
  final String? type;

  const TermsAndConditionScreen({super.key, this.type});

  /// Decode and aggressively clean HTML by removing all unwanted spacing elements.
  String prepareHtml(String html) {
    try {
      String decoded = Uri.decodeFull(html);

      // Remove all class and style attributes to prevent conflicts.
      decoded = decoded.replaceAll(RegExp(r' (class|style)="[^"]*"'), '');

      // Remove specific, known empty tags and line breaks that add space.
      decoded = decoded.replaceAll(RegExp(r'<p[^>]*>\s*&nbsp;\s*</p>'), '');
      decoded = decoded.replaceAll(RegExp(r'<span[^>]*>\s*&nbsp;\s*</span>'), '');
      decoded = decoded.replaceAll(RegExp(r'<span[^>]*></span>'), '');
      decoded = decoded.replaceAll(RegExp(r'<br[^>]*>'), ''); // Remove <br> tags
      decoded = decoded.replaceAll(RegExp(r'LineBreakBlob'), ''); // Remove specific blob tags
      decoded = decoded.replaceAll(RegExp(r'SCXW161739274 BCX0'), ''); // Remove specific class strings

      return decoded;
    } catch (e) {
      debugPrint("Error decoding HTML: $e");
      return html;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    final htmlData = type == "privacy"
        ? Constant.privacyPolicy
        : Constant.termsAndConditions;

    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        centerTitle: false,
        automaticallyImplyLeading: false,
        titleSpacing: 0,
        leading: InkWell(
          onTap: () => Get.back(),
          child: Icon(
            Icons.chevron_left_outlined,
            color:
                themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
          ),
        ),
        title: Text(
          type == "privacy" ? "Privacy Policy".tr : "Terms & Conditions".tr,
          style: TextStyle(
            color: themeChange.getThem()
                ? AppThemeData.grey100
                : AppThemeData.grey800,
            fontFamily: AppThemeData.bold,
            fontSize: 18,
          ),
        ),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: Container(
            color: themeChange.getThem()
                ? AppThemeData.grey700
                : AppThemeData.grey200,
            height: 4.0,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: SingleChildScrollView(
          child: Html(
            shrinkWrap: true,
            data: prepareHtml(htmlData),
            style: {
              // Target all elements to reset their margins and padding.
              // This is a more comprehensive approach.
              "*": Style(
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
                lineHeight: LineHeight.em(1.3),
                fontSize: FontSize(15.0),
                color: themeChange.getThem()
                    ? AppThemeData.grey100
                    : AppThemeData.grey800,
                fontFamily: AppThemeData.medium,
              ),
              // Apply specific, small bottom margin to paragraphs for readability.
              "p": Style(
                margin: Margins.only(bottom: 8.0),
              ),
              // Apply specific margin for headings to separate them from text.
              "h1, h2": Style(
                margin: Margins.symmetric(vertical: 12.0),
                lineHeight: LineHeight.em(1.2),
              ),
              // Adjust list item spacing
              "li": Style(
                margin: Margins.only(bottom: 4.0),
              ),
            },
          ),
        ),
      ),
    );
  }
}