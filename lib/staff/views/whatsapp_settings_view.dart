import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../system/providers/settings_provider.dart';

class WhatsAppSettingsView extends StatefulWidget {
  const WhatsAppSettingsView({super.key});

  @override
  State<WhatsAppSettingsView> createState() => _WhatsAppSettingsViewState();
}

class _WhatsAppSettingsViewState extends State<WhatsAppSettingsView> {
  late TextEditingController _phoneController;
  late TextEditingController _instanceIdController;
  late TextEditingController _tokenController;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _phoneController =
        TextEditingController(text: settings.whatsappSenderNumber);
    _instanceIdController =
        TextEditingController(text: settings.whatsappInstanceId);
    _tokenController = TextEditingController(text: settings.whatsappToken);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _instanceIdController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('WhatsApp Settings',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF455A64),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionHeader('WhatsApp Automation'),
            const SizedBox(height: 12),
            _buildSettingCard(
              title: 'Auto WhatsApp Notice',
              subtitle:
                  'Send WhatsApp message automatically after "Arrived" update',
              trailing: Switch(
                value: settings.isWhatsAppEnabled,
                activeTrackColor: const Color(0xFF455A64).withValues(alpha: 0.5),
                activeColor: const Color(0xFF455A64),
                onChanged: (val) {
                  settings.setWhatsAppEnabled(val);
                },
              ),
            ),
            if (settings.isWhatsAppEnabled) ...[
              const SizedBox(height: 30),
              _buildSectionHeader('Notification Method'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text('Use WhatsApp App',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Opens the app on this phone'),
                      value: 'app',
                      groupValue: settings.whatsappMethod,
                      activeColor: const Color(0xFF455A64),
                      onChanged: (val) => settings.setWhatsAppMethod(val!),
                    ),
                    const Divider(height: 1),
                    RadioListTile<String>(
                      title: const Text('Use WhatsApp API Gateway',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text(
                          'Sends automatically via Server (UltraMsg)'),
                      value: 'api',
                      groupValue: settings.whatsappMethod,
                      activeColor: const Color(0xFF455A64),
                      onChanged: (val) => settings.setWhatsAppMethod(val!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              _buildSectionHeader(settings.whatsappMethod == 'app'
                  ? 'Sender Configuration'
                  : 'API Configuration'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (settings.whatsappMethod == 'app') ...[
                      const Text(
                        'Sender Reference Number',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: '+964 771 950 1156',
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.phone_rounded, size: 20),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        onChanged: (val) =>
                            settings.setWhatsAppSenderNumber(val),
                      ),
                    ] else ...[
                      const Text(
                        'UltraMsg Instance ID',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _instanceIdController,
                        decoration: InputDecoration(
                          hintText: 'e.g. instance12345',
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.hub_rounded, size: 20),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        onChanged: (_) => settings.setWhatsAppApiCredentials(
                            _instanceIdController.text, _tokenController.text),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'UltraMsg Token',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _tokenController,
                        decoration: InputDecoration(
                          hintText: 'e.g. kjsd67sh28...',
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.key_rounded, size: 20),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        onChanged: (_) => settings.setWhatsAppApiCredentials(
                            _instanceIdController.text, _tokenController.text),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.info_outline_rounded,
                            size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            settings.whatsappMethod == 'app'
                                ? 'This number is used for reference in automated logs.'
                                : 'Credentials provided by UltraMsg or similar gateway.',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingCard(
      {required String title,
      required String subtitle,
      required Widget trailing}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
