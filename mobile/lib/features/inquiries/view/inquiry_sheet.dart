import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoints.dart';
import '../../../features/auth/data/auth_repository.dart';

class InquirySheet extends StatefulWidget {
  const InquirySheet({
    super.key,
    required this.propertyId,
    this.onSubmitted,
  });

  final int propertyId;
  final VoidCallback? onSubmitted;

  @override
  State<InquirySheet> createState() => _InquirySheetState();
}

class _InquirySheetState extends State<InquirySheet> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _message = TextEditingController();

  bool _sending = false;
  bool _loggedIn = false;
  bool _loadingProfile = false;
  String? _profileError;

  /// When logged in, user can decide whether to include the editable contact fields.
  /// If false, we omit them and let the backend auto-fill from the account.
  bool _includeContact = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final token = await AuthRepository.instance.readAccessToken();
    final logged = token != null && token.isNotEmpty;
    if (!mounted) return;
    setState(() => _loggedIn = logged);
    if (logged) {
      await _loadProfile(); // prefill
    }
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loadingProfile = true;
      _profileError = null;
    });
    try {
      final dio = DioClient.instance.dio;
      final res = await dio.get(Api.me);
      final Map<String, dynamic> j = Map<String, dynamic>.from(res.data as Map);

      String? from(Map m, List<String> keys) {
        for (final k in keys) {
          final v = m[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
          if (v is Map) {
            final nested = from(v, keys);
            if (nested != null && nested.isNotEmpty) return nested;
          }
        }
        return null;
      }

      // Name: try full_name, name, first/last, username
      final fullName = from(j, ['full_name', 'name']) ??
          [
            from(j, ['first_name']) ?? '',
            from(j, ['last_name']) ?? '',
          ].where((s) => s.isNotEmpty).join(' ').trim();
      final name =
          (fullName.isNotEmpty ? fullName : from(j, ['username'])) ?? '';

      // Email & phone: try common keys and nested profile/mobile
      final email = from(j, ['email']);
      final phone = from(j, ['phone', 'mobile', 'profile']);

      if (name.isNotEmpty) _name.text = name;
      if (email != null) _email.text = email;
      if (phone != null) _phone.text = phone;
    } on DioException catch (e) {
      _profileError = 'Failed to load profile: '
          '${e.response?.statusCode ?? ''} ${e.message}';
    } catch (e) {
      _profileError = 'Failed to load profile: $e';
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    // Guests must provide name + one contact; logged-in users can send blank (backend will auto-fill)
    if (!_loggedIn) {
      if (!_form.currentState!.validate()) return;
    }

    setState(() => _sending = true);
    try {
      final dio = DioClient.instance.dio;
      final payload = <String, dynamic>{
        'property_id': widget.propertyId,
      };

      final msg = _message.text.trim();
      if (msg.isNotEmpty) payload['message'] = msg;

      if (!_loggedIn) {
        // Guests must include contact info
        payload['name'] = _name.text.trim();
        final email = _email.text.trim();
        final phone = _phone.text.trim();
        if (email.isNotEmpty) payload['email'] = email;
        if (phone.isNotEmpty) payload['phone'] = phone;
      } else if (_includeContact) {
        // Logged-in users: include if they want to send edited details
        final name = _name.text.trim();
        final email = _email.text.trim();
        final phone = _phone.text.trim();
        if (name.isNotEmpty) payload['name'] = name;
        if (email.isNotEmpty) payload['email'] = email;
        if (phone.isNotEmpty) payload['phone'] = phone;
      }
      await dio.post(Api.inquiries, data: payload);

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inquiry sent')),
      );
      widget.onSubmitted?.call();
    } on DioException catch (e) {
      if (!mounted) return;
      final code = e.response?.statusCode;
      final msg = e.response?.data?.toString() ?? e.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed ($code): $msg')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
          left: 16, right: 16, top: 16, bottom: bottomInset + 16),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ask about this property',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),

              // Logged-in users: optional contact block (prefilled)
              if (_loggedIn) ...[
                Row(
                  children: [
                    Switch(
                      value: _includeContact,
                      onChanged: _sending
                          ? null
                          : (v) => setState(() => _includeContact = v),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Include my contact details',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
                if (_loadingProfile)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: LinearProgressIndicator(),
                  ),
                if (_profileError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Text(_profileError!,
                        style: const TextStyle(color: Colors.red)),
                  ),
                _ContactFields(
                  name: _name,
                  email: _email,
                  phone: _phone,
                  enabled: _includeContact && !_loadingProfile,
                  requiredForGuests: false,
                ),
                const SizedBox(height: 8),
              ],

              // Guests: must enter name + one contact
              if (!_loggedIn)
                _ContactFields(
                  name: _name,
                  email: _email,
                  phone: _phone,
                  enabled: !_sending,
                  requiredForGuests: true,
                ),

              TextFormField(
                controller: _message,
                decoration: const InputDecoration(labelText: 'Message'),
                minLines: 2,
                maxLines: 4,
              ),
              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _submit,
                  icon: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                  label: Text(_sending ? 'Sending...' : 'Send'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContactFields extends StatelessWidget {
  const _ContactFields({
    required this.name,
    required this.email,
    required this.phone,
    required this.enabled,
    required this.requiredForGuests,
  });

  final TextEditingController name;
  final TextEditingController email;
  final TextEditingController phone;
  final bool enabled;
  final bool requiredForGuests;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: name,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Name'),
          textInputAction: TextInputAction.next,
          validator: requiredForGuests
              ? (v) =>
                  (v == null || v.trim().isEmpty) ? 'Name is required' : null
              : null,
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: email,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Email'),
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: phone,
          enabled: enabled,
          decoration: const InputDecoration(labelText: 'Phone'),
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: requiredForGuests
              ? (v) {
                  final emailText = email.text.trim();
                  final phoneText = v?.trim() ?? '';
                  if (emailText.isEmpty && phoneText.isEmpty) {
                    return 'Provide email or phone';
                  }
                  return null;
                }
              : null,
        ),
      ],
    );
  }
}
