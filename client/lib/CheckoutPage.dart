import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:houseriteapp/ThemeProvider.dart';
import 'package:cached_network_image/cached_network_image.dart';
// import 'package:supabase_flutter/supabase_flutter.dart'; // TODO: Migrate to FastAPI
import 'package:flutter/services.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';

class CheckoutPage extends StatefulWidget {
  final String propertyImage;
  final String propertyTitle;
  final String propertyPrice;
  final String propertyLocation;
  final String propertyId;
  final String? token; // Add this for FastAPI authentication

  const CheckoutPage({
    super.key,
    required this.propertyImage,
    required this.propertyTitle,
    required this.propertyPrice,
    required this.propertyLocation,
    required this.propertyId,
    this.token,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _paymentSuccess = false;
  bool _isGeneratingInvoice = false;
  bool _isLoadingUserData = false;

  // User data variables
  String? _userEmail;
  String? _userName;
  String? _userPhone;
  
  // Secure storage for token retrieval
  final _secureStorage = const FlutterSecureStorage();

  // TODO: Migrate to FastAPI - get user data from ApiService
  // final supabase = Supabase.instance.client;

  String _formatPrice(String price) {
    try {
      final cleanPrice = price.replaceAll(RegExp(r'[^0-9]'), '');
      final numValue = double.tryParse(cleanPrice) ?? 0;
      return '₦${NumberFormat('#,##0').format(numValue)}';
    } catch (e) {
      return price;
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    setState(() {
      _isLoadingUserData = true;
    });

    try {
      // Get token from widget parameter
      String? token = widget.token;
      
      // If no token from widget, try to get from route arguments
      if ((token == null || token.isEmpty) && mounted) {
        final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
        token = args?['token'] as String?;
      }
      
      // If still no token, try to get from secure storage
      if ((token == null || token.isEmpty) && mounted) {
        token = await _secureStorage.read(key: 'auth_token');
      }
      
      debugPrint('Token in _fetchUserData: ${token?.isNotEmpty == true ? 'Found' : 'Not found'}');
      
      // Fetch user data from FastAPI if token is available
      if (token != null && token.isNotEmpty) {
        try {
          final userData = await ApiService.getCurrentUser(token: token);
          
          final firstName = userData['first_name']?.toString() ?? '';
          final lastName = userData['last_name']?.toString() ?? '';
          final userName = '$firstName $lastName'.trim();

          setState(() {
            _userEmail = userData['email']?.toString() ?? 'Not provided';
            _userName = userName.isNotEmpty ? userName : 'Guest User';
            _userPhone = userData['phone_number']?.toString() ?? 'Not provided';
          });
          
          debugPrint('User data fetched successfully: $_userName, $_userEmail');
        } catch (apiError) {
          debugPrint('API error fetching user: $apiError');
          // Fallback if API fails
          setState(() {
            _userEmail = 'user@example.com';
            _userName = 'Guest User';
            _userPhone = 'Not provided';
          });
        }
      } else {
        debugPrint('No token available for user fetch');
        // Fallback if no token provided
        setState(() {
          _userEmail = 'user@example.com';
          _userName = 'Guest User';
          _userPhone = 'Not provided';
        });
      }
    } catch (e) {
      debugPrint('Error fetching user data: $e');
      setState(() {
        _userEmail = 'user@example.com';
        _userName = 'Guest User';
        _userPhone = 'Not provided';
      });
    } finally {
      setState(() {
        _isLoadingUserData = false;
      });
    }
  }

  Future<void> _showPaymentSuccessDialog() async {
    final theme = Theme.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            backgroundColor: theme.cardColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            title: Text(
              'Payment Invoice Generated!',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
              ),
            ),
            content: Text(
              'Payment invoice has been generated with bank details.',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        );
      },
    );

    setState(() {
      _paymentSuccess = true;
    });
  }

  Future<Map<String, dynamic>?> _getBankDetails() async {
    try {
      // Fetch bank details from FastAPI
      final bankDetails = await ApiService.getBankDetails(token: widget.token);
      return bankDetails;
    } catch (e) {
      debugPrint('Error fetching bank details: $e');
      return null;
    }
  }

  Future<void> _generateInvoice() async {
    if (_isGeneratingInvoice || _isLoadingUserData) return;

    setState(() {
      _isGeneratingInvoice = true;
    });

    try {
      final bankDetails = await _getBankDetails();
      final bankName = bankDetails?['bank_name'] ?? 'Jaiz Bank';
      final accountNumber = bankDetails?['account_number'] ?? '1234 5678 9012 3456';
      final accountName = bankDetails?['account_name'] ?? 'Houserite Ltd';

      // Show invoice details directly
      _showInvoiceDetails(bankName, accountNumber, accountName);

      _showPaymentSuccessDialog();
    } catch (error) {
      _showErrorDialog('Failed to generate invoice: $error');
    } finally {
      setState(() {
        _isGeneratingInvoice = false;
      });
    }
  }

  void _showInvoiceDetails(String bankName, String accountNumber, String accountName) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text(
          'Bank Transfer Details',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please transfer the amount to:',
                style: TextStyle(
                  color: theme.colorScheme.onSurface.withOpacity(0.8),
                ),
              ),
              SizedBox(height: 16),
              _buildInvoiceDetailRow('Bank:', bankName, theme),
              _buildInvoiceDetailRow('Account Name:', accountName, theme),
              _buildInvoiceDetailRow('Account Number:', accountNumber, theme),
              _buildInvoiceDetailRow('Reference:', widget.propertyId, theme),
              _buildInvoiceDetailRow('Amount:', _formatPrice(widget.propertyPrice), theme),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Important: Include Property ID (${widget.propertyId}) in transfer reference',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CLOSE',
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // You could copy details to clipboard here
              _copyToClipboard(bankName, accountNumber, accountName);
            },
            child: Text('COPY DETAILS'),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceDetailRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyToClipboard(String bankName, String accountNumber, String accountName) async {
    final text = '''
Bank: $bankName
Account Name: $accountName
Account Number: $accountNumber
Reference: ${widget.propertyId}
Amount: ${_formatPrice(widget.propertyPrice)}
''';

    await Clipboard.setData(ClipboardData(text: text));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Bank details copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showErrorDialog(String message) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.cardColor,
        title: Text(
          'Error',
          style: TextStyle(color: theme.colorScheme.onSurface),
        ),
        content: Text(
          message,
          style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'OK',
              style: TextStyle(color: theme.colorScheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor: theme.appBarTheme.foregroundColor,
      ),
      backgroundColor: theme.colorScheme.surface,
      body: _isLoadingUserData
          ? const Center(child: CircularProgressIndicator())
          : (_paymentSuccess
          ? SingleChildScrollView(child: _buildSuccessView(themeProvider, theme))
          : _buildCheckoutForm(themeProvider, theme)),
    );
  }

  Widget _buildCheckoutForm(ThemeProvider themeProvider, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Property Summary Card
          Card(
            color: theme.cardColor,
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: CachedNetworkImageProvider(widget.propertyImage),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.propertyTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: theme.colorScheme.onSurface,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatPrice(widget.propertyPrice),
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.propertyLocation,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: theme.colorScheme.outline.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            'ID: ${widget.propertyId}',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Customer Info Card
          Card(
            color: theme.cardColor,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildUserInfoRow('Name', _userName ?? 'Loading...', theme),
                  _buildUserInfoRow('Email', _userEmail ?? 'Loading...', theme),
                  if (_userPhone != null && _userPhone != 'Not provided')
                    _buildUserInfoRow('Phone', _userPhone!, theme),
                  const SizedBox(height: 8),
                  if (_isLoadingUserData)
                    Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Loading user data...',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Payment Methods
          Text(
            'Payment Method',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),

          // Bank Transfer - Only option
          Card(
            color: theme.cardColor,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(Icons.account_balance, color: theme.colorScheme.primary),
              title: Text(
                'Bank Transfer',
                style: TextStyle(color: theme.colorScheme.onSurface),
              ),
              subtitle: Text(
                'Generate invoice with bank details',
                style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6)),
              ),
              trailing: const Icon(Icons.check_circle, color: Colors.green),
            ),
          ),

          const SizedBox(height: 32),

          // Bank Transfer Instructions
          Text(
            'Bank Transfer Instructions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildBankTransferInfo(themeProvider, theme),
          const SizedBox(height: 24),

          // Generate Invoice Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
              ),
              onPressed: (_isGeneratingInvoice || _isLoadingUserData)
                  ? null
                  : _generateInvoice,
              child: _isGeneratingInvoice
                  ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 24),
                  const SizedBox(width: 10),
                  Text(
                    'Generate Invoice',
                    style: TextStyle(fontSize: 18),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildUserInfoRow(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankTransferInfo(ThemeProvider themeProvider, ThemeData theme) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getBankDetails(),
      builder: (context, snapshot) {
        final bankDetails = snapshot.data;
        final bankName = bankDetails?['bank_name'] ?? 'Jaiz Bank';
        final accountNumber = bankDetails?['account_number'] ?? '1234 5678 9012 3456';
        final accountName = bankDetails?['account_name'] ?? 'Houserite Ltd';
        final additionalInfo = bankDetails?['additional_info'];

        return Card(
          color: theme.cardColor,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bank transfer details will be displayed in the invoice:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                _buildBankDetailRow('Bank Name', bankName, theme),
                _buildBankDetailRow('Account Number', accountNumber, theme),
                _buildBankDetailRow('Account Name', accountName, theme),
                _buildBankDetailRow('Reference', widget.propertyId, theme, isReference: true),
                _buildBankDetailRow('Amount', _formatPrice(widget.propertyPrice), theme),
                if (additionalInfo != null && additionalInfo.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.colorScheme.secondary.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      additionalInfo,
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: theme.colorScheme.primary.withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    'Important: Include the Property ID (${widget.propertyId}) in the transfer reference. '
                        'Your booking will be confirmed within 30 minutes when payment is received.',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBankDetailRow(String label, String value, ThemeData theme,
      {bool isReference = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: isReference ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                fontWeight: isReference ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(ThemeProvider themeProvider, ThemeData theme) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_outline,
                color: theme.colorScheme.primary,
                size: 80,
              ),
              const SizedBox(height: 24),
              Text(
                'Invoice Generated Successfully!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outline.withOpacity(0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance,
                      color: theme.colorScheme.primary,
                      size: 50,
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Bank transfer details have been displayed.',
                      style: TextStyle(
                        fontSize: 16,
                        color: theme.colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'You can copy the details to clipboard for easy transfer.',
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Property: ${widget.propertyTitle}',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Location: ${widget.propertyLocation}',
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Property'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  setState(() {
                    _paymentSuccess = false;
                  });
                },
                child: Text(
                  'Generate Another Invoice',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}