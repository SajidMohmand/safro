import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/auth_service.dart';
import '../services/db.dart';
import '../widgets/common.dart';

class SafetyTab extends StatelessWidget {
  final UserProfile profile;
  const SafetyTab({super.key, required this.profile});

  static Future<void> _launchSms(String phone, String body) async {
    final clean = phone.replaceAll(RegExp(r'[\s\-]'), '');
    final uri = Uri.parse('sms:$clean?body=${Uri.encodeComponent(body)}');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static Future<void> _launchCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[\s\-]'), '');
    final uri = Uri.parse('tel:$clean');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  static Future<void> _launchWhatsApp(String phone, String text) async {
    var clean = phone.replaceAll(RegExp(r'[\s\+\-\(\)]'), '');
    if (clean.startsWith('0')) clean = '92${clean.substring(1)}';
    final uri = Uri.parse('https://wa.me/$clean?text=${Uri.encodeComponent(text)}');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _addOrEditContact(BuildContext context, {Contact? existing, int currentCount = 0}) async {
    if (existing == null && currentCount >= 3) {
      showSnack(context, 'You can add up to 3 trusted contacts.', error: true);
      return;
    }

    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(
      text: existing != null
          ? existing.phone.replaceFirst('+92', '').replaceFirst('+92 ', '').trim()
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SheetHandle(),
          Text(existing == null ? 'Add trusted contact' : 'Edit trusted contact', style: ts(20, w: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('They will receive your live trip tracking link when you ride.', style: ts(13, c: AppColors.grey)),
          const SizedBox(height: 16),
          TextField(
            controller: nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name (e.g. Ammi, Sister, Sara)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Mobile number',
              prefixText: '+92 ',
              hintText: '300 1234567',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: existing == null ? 'Save contact' : 'Update contact',
            onPressed: () async {
              final rawName = nameController.text.trim();
              final rawPhone = phoneController.text.trim();
              if (rawName.isEmpty) return;

              final formattedPhone = Db.formatPhone(rawPhone);
              if (existing == null) {
                await Db.addContact(profile.uid, rawName, formattedPhone);
              } else {
                await Db.updateContact(profile.uid, existing.id, rawName, formattedPhone);
              }

              if (ctx.mounted) Navigator.pop(ctx);

              if (existing == null && formattedPhone.isNotEmpty && context.mounted) {
                _showNotifyInviteSheet(context, rawName, formattedPhone);
              }
            },
          ),
        ]),
      ),
    );
  }

  void _showNotifyInviteSheet(BuildContext context, String contactName, String phone) {
    final note = 'Hi $contactName, I added you as my trusted safety contact on Safro. '
        'You will receive live tracking links whenever I take a ride.';
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHandle(),
            Text('Contact Saved!', style: ts(20, w: FontWeight.w800, c: AppColors.ink)),
            const SizedBox(height: 6),
            Text('Notify $contactName that they are your emergency safety contact:', style: ts(13.5, c: AppColors.grey)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.message_outlined, size: 20, color: AppColors.ink),
                  label: const Text('Send SMS', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _launchSms(phone, note);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline, size: 20, color: Colors.white),
                  label: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    minimumSize: const Size(0, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _launchWhatsApp(phone, note);
                  },
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _showContactOptions(BuildContext context, Contact c) {
    final hasPhone = c.phone.isNotEmpty;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SheetHandle(),
              Row(children: [
                Avatar(c.name, size: 48, bg: const Color(0xFFE8DCF1), fg: const Color(0xFF2B1E3F)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.name, style: ts(18, w: FontWeight.bold, c: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(hasPhone ? c.phone : 'No phone number set', style: ts(13.5, c: AppColors.grey)),
                  ]),
                ),
              ]),
              const SizedBox(height: 20),
              if (hasPhone) ...[
                ListTile(
                  leading: const Icon(Icons.phone_outlined, color: AppColors.ink),
                  title: Text('Call ${c.name}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _launchCall(c.phone);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.message_outlined, color: AppColors.ink),
                  title: const Text('Send SMS Test Link', style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _launchSms(c.phone, 'Hi ${c.name}, this is a test from Safro safety features.');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.chat_bubble_outline, color: AppColors.green),
                  title: const Text('Send WhatsApp Message', style: TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _launchWhatsApp(c.phone, 'Hi ${c.name}, this is a test from Safro safety features.');
                  },
                ),
              ],
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.ink),
                title: const Text('Edit contact', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(ctx);
                  _addOrEditContact(context, existing: c);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.red),
                title: const Text('Remove contact', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text('Remove ${c.name}?'),
                      content: const Text('They will no longer receive your live trip tracking links.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Remove', style: TextStyle(color: AppColors.red)),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    await Db.removeContact(profile.uid, c.id);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusRow(IconData icon, String title, String sub,
          {Widget? trailing, Color? iconColor}) =>
      Row(children: [
        Container(
          width: 30,
          alignment: Alignment.centerLeft,
          child: Icon(icon, color: iconColor ?? const Color(0xFF2B2145), size: 26),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: ts(16, w: FontWeight.w700, c: const Color(0xFF2B2145))),
            const SizedBox(height: 2),
            Text(sub, style: ts(12.5, c: AppColors.grey, h: 1.4)),
          ]),
        ),
        if (trailing != null) trailing,
      ]);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F3EE),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            Text('Safety', style: ts(30, w: FontWeight.w800, ls: -.5, c: const Color(0xFF2B2145))),
            const SizedBox(height: 18),

            // Trusted contacts
            StreamBuilder<List<Contact>>(
              stream: Db.contacts(profile.uid),
              builder: (context, snap) {
                final list = snap.data ?? [];
                return AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Trusted contacts', style: ts(16, w: FontWeight.w700, c: AppColors.grey)),
                        Text('${list.length}/3 added', style: ts(13, w: FontWeight.w600, c: AppColors.grey)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final c in list)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => _showContactOptions(context, c),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(children: [
                            Avatar(
                              c.name,
                              size: 44,
                              bg: const Color(0xFFE8DCF1),
                              fg: const Color(0xFF2B1E3F),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    style: ts(16, w: FontWeight.w700, c: const Color(0xFF2B2145)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.phone.isNotEmpty ? c.phone : 'Tap to add mobile number',
                                    style: ts(12.5, c: AppColors.grey),
                                  ),
                                ],
                              ),
                            ),
                            if (c.phone.isNotEmpty) ...[
                              IconButton(
                                icon: const Icon(Icons.phone_outlined, size: 20, color: Color(0xFF117770)),
                                tooltip: 'Call ${c.name}',
                                onPressed: () => _launchCall(c.phone),
                              ),
                              IconButton(
                                icon: const Icon(Icons.message_outlined, size: 20, color: Color(0xFF117770)),
                                tooltip: 'Message ${c.name}',
                                onPressed: () => _showContactOptions(context, c),
                              ),
                            ] else
                              const Pill(
                                'Tap to setup',
                                bg: Color(0xFFFBECEB),
                                fg: AppColors.red,
                                weight: FontWeight.w700,
                              ),
                          ]),
                        ),
                      ),
                    const SizedBox(height: 10),
                    if (list.length < 3)
                      BorderButton(
                        label: 'Add Contact',
                        textColor: const Color(0xFF2B1E3F),
                        borderColor: const Color(0xFF2B1E3F),
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        onPressed: () => _addOrEditContact(context, currentCount: list.length),
                      ),
                    const SizedBox(height: 6),
                    Center(child: Text('Tap any contact to call, message, edit or remove', style: ts(11.5, c: AppColors.grey))),
                  ]),
                );
              },
            ),
            const SizedBox(height: 14),

            // Share every trip
            AppCard(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Share every trip\nautomatically',
                        style: ts(16, w: FontWeight.w700, h: 1.3, c: const Color(0xFF2B2145))),
                    const SizedBox(height: 4),
                    Text(
                      profile.shareEveryTrip
                          ? 'Active: Live link sent to contacts automatically'
                          : 'Off: Only shared when selected during booking',
                      style: ts(12.5, c: AppColors.grey),
                    ),
                  ]),
                ),
                Switch.adaptive(
                  value: profile.shareEveryTrip,
                  thumbColor: WidgetStateProperty.all(Colors.white),
                  activeColor: Colors.white,
                  activeTrackColor: const Color(0xFF117770),
                  trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                  onChanged: (v) => Db.setShareEvery(profile.uid, v),
                ),
              ]),
            ),
            const SizedBox(height: 14),

            AppCard(
              child: _statusRow(
                Icons.lock_outline_rounded,
                'Ride PIN',
                'New code every trip.\nAlways on.',
                trailing: const Pill(
                  'Enabled',
                  bg: Color(0xFFDCEFEB),
                  fg: Color(0xFF117770),
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),

            AppCard(
              child: _statusRow(
                Icons.person_pin_outlined,
                'Verified drivers only',
                'NIC, license, photo checked.\nEvery driver.',
                trailing: const Pill(
                  '100%',
                  bg: Color(0xFFDCEFEB),
                  fg: Color(0xFF117770),
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 14),

            // SOS
            AppCard(
              color: const Color(0xFFF8E6E2),
              borderColor: Colors.transparent,
              onTap: () => showSnack(context, 'During a trip, hold the SOS button for 3 seconds.'),
              child: _statusRow(
                Icons.verified_user_outlined,
                'SOS',
                'Reaches your trusted contacts and local response team.',
                iconColor: Colors.red,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: AuthService.signOut,
                child: Text('Log out', style: ts(14, w: FontWeight.w600, c: AppColors.grey)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
