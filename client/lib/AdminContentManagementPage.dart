import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';

class AdminContentManagementPage extends StatefulWidget {
  const AdminContentManagementPage({super.key});

  @override
  State<AdminContentManagementPage> createState() =>
      _AdminContentManagementPageState();
}

class _AdminContentManagementPageState
    extends State<AdminContentManagementPage> {
  final _secureStorage = const FlutterSecureStorage();
  String? _token;
  bool _isLoading = true;
  String? _error;

  // Bank Details
  late TextEditingController _bankNameController;
  late TextEditingController _accountNumberController;
  late TextEditingController _accountNameController;

  // Other content fields
  late TextEditingController _termsAndConditionsController;
  late TextEditingController _privacyPolicyController;

  bool _isSaving = false;
  bool _bankDetailsSaved = false;
  bool _termsSaved = false;
  bool _privacySaved = false;

  @override
  void initState() {
    super.initState();
    _bankNameController = TextEditingController();
    _accountNumberController = TextEditingController();
    _accountNameController = TextEditingController();
    _termsAndConditionsController = TextEditingController();
    _privacyPolicyController = TextEditingController();
    _loadToken();
  }

  @override
  void dispose() {
    _bankNameController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    _termsAndConditionsController.dispose();
    _privacyPolicyController.dispose();
    super.dispose();
  }

  Future<void> _loadToken() async {
    _token = await _secureStorage.read(key: 'auth_token');
    if (_token != null && mounted) {
      await _loadContent();
    }
  }

  Future<void> _loadContent() async {
    if (_token == null) return;

    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Fetch bank details
      final bankDetails = await ApiService.getBankDetails(token: _token);

      // Fetch terms and conditions
      final termsContent = await ApiService.getContent(
        contentType: 'terms_and_conditions',
        token: _token,
      );

      // Fetch privacy policy
      final privacyContent = await ApiService.getContent(
        contentType: 'privacy_policy',
        token: _token,
      );

      setState(() {
        _bankNameController.text = bankDetails['bank_name'] ?? '';
        _accountNumberController.text = bankDetails['account_number'] ?? '';
        _accountNameController.text = bankDetails['account_name'] ?? '';
        _termsAndConditionsController.text = termsContent['content'] ?? '';
        _privacyPolicyController.text = privacyContent['content'] ?? '';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Error loading content: $e';
        _isLoading = false;
      });
      debugPrint('Error loading content: $e');
    }
  }

  Future<void> _saveBankDetails() async {
    if (_token == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final bankDetails = {
        'bank_name': _bankNameController.text.trim(),
        'account_number': _accountNumberController.text.trim(),
        'account_name': _accountNameController.text.trim(),
      };

      await ApiService.saveBankDetails(
        bankDetails: bankDetails,
        token: _token!,
      );

      setState(() {
        _bankDetailsSaved = true;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Bank details saved successfully'),
          duration: Duration(seconds: 2),
        ),
      );

      // Reset the saved indicator after 2 seconds
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() {
          _bankDetailsSaved = false;
        });
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error saving bank details: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveTermsAndConditions() async {
    if (_token == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await ApiService.saveContent(
        contentType: 'terms_and_conditions',
        data: {'content': _termsAndConditionsController.text.trim()},
        token: _token!,
      );

      setState(() {
        _termsSaved = true;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Terms & Conditions saved successfully'),
          duration: Duration(seconds: 2),
        ),
      );

      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() {
          _termsSaved = false;
        });
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error saving Terms & Conditions: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _savePrivacyPolicy() async {
    if (_token == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await ApiService.saveContent(
        contentType: 'privacy_policy',
        data: {'content': _privacyPolicyController.text.trim()},
        token: _token!,
      );

      setState(() {
        _privacySaved = true;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Privacy Policy saved successfully'),
          duration: Duration(seconds: 2),
        ),
      );

      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() {
          _privacySaved = false;
        });
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error saving Privacy Policy: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Content Management'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Content Management'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline,
                  size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadContent,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Content Management'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bank Details Section
            _buildSectionHeader(
              title: 'Payment Account Details',
              subtitle: 'Manage bank details shown on checkout page',
              icon: Icons.account_balance,
              theme: theme,
            ),
            const SizedBox(height: 16),
            _buildBankDetailsForm(theme),
            const SizedBox(height: 40),

            // Terms & Conditions Section
            _buildSectionHeader(
              title: 'Terms & Conditions',
              subtitle: 'Manage terms displayed to users',
              icon: Icons.description,
              theme: theme,
            ),
            const SizedBox(height: 16),
            _buildTermsAndConditionsForm(theme),
            const SizedBox(height: 40),

            // Privacy Policy Section
            _buildSectionHeader(
              title: 'Privacy Policy',
              subtitle: 'Manage privacy policy displayed to users',
              icon: Icons.privacy_tip,
              theme: theme,
            ),
            const SizedBox(height: 16),
            _buildPrivacyPolicyForm(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    required ThemeData theme,
  }) {
    return Row(
      children: [
        Icon(icon, size: 32, color: theme.colorScheme.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBankDetailsForm(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Bank Name
          TextField(
            controller: _bankNameController,
            decoration: InputDecoration(
              labelText: 'Bank Name',
              hintText: 'e.g., Jaiz Bank',
              prefixIcon: const Icon(Icons.account_balance),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Account Number
          TextField(
            controller: _accountNumberController,
            decoration: InputDecoration(
              labelText: 'Account Number',
              hintText: 'e.g., 1234 5678 9012 3456',
              prefixIcon: const Icon(Icons.credit_card),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Account Name
          TextField(
            controller: _accountNameController,
            decoration: InputDecoration(
              labelText: 'Account Name',
              hintText: 'e.g., Houserite Ltd',
              prefixIcon: const Icon(Icons.person),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveBankDetails,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: _bankDetailsSaved
                    ? Colors.green
                    : theme.colorScheme.primary,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      _bankDetailsSaved ? Icons.check : Icons.save,
                    ),
              label: Text(
                _bankDetailsSaved ? 'Saved Successfully' : 'Save Bank Details',
              ),
            ),
          ),

          // Info Box
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'These details will be displayed on the checkout page for customers making payment transfers.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsAndConditionsForm(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Terms & Conditions Text Field
          TextField(
            controller: _termsAndConditionsController,
            maxLines: 10,
            decoration: InputDecoration(
              labelText: 'Terms & Conditions',
              hintText: 'Enter the terms and conditions text...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveTermsAndConditions,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: _termsSaved
                    ? Colors.green
                    : theme.colorScheme.primary,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      _termsSaved ? Icons.check : Icons.save,
                    ),
              label: Text(
                _termsSaved ? 'Saved Successfully' : 'Save Terms & Conditions',
              ),
            ),
          ),

          // Info Box
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'These terms will be displayed to users on the Terms of Service page.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyPolicyForm(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          // Privacy Policy Text Field
          TextField(
            controller: _privacyPolicyController,
            maxLines: 10,
            decoration: InputDecoration(
              labelText: 'Privacy Policy',
              hintText: 'Enter the privacy policy text...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _savePrivacyPolicy,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                backgroundColor: _privacySaved
                    ? Colors.green
                    : theme.colorScheme.primary,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      _privacySaved ? Icons.check : Icons.save,
                    ),
              label: Text(
                _privacySaved ? 'Saved Successfully' : 'Save Privacy Policy',
              ),
            ),
          ),

          // Info Box
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: theme.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'These terms will be displayed to users on the Privacy Policy page.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComingSoonSection({
    required String title,
    required IconData icon,
    required ThemeData theme,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.dividerColor.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 32, color: theme.disabledColor),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Coming Soon',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
