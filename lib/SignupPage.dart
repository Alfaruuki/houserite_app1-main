import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _dateController = TextEditingController();

  String? _selectedUserType;
  String? _selectedState;
  bool _isLoading = false;
  bool _signupSuccess = false;
  DateTime? _selectedDate;

  final _userTypes = ['Buyer', 'Agent', 'Landlord'];
  final _nigerianStates = [
    'Abia', 'Adamawa', 'Akwa Ibom', 'Anambra', 'Bauchi', 'Bayelsa',
    'Benue', 'Borno', 'Cross River', 'Delta', 'Ebonyi', 'Edo',
    'Ekiti', 'Enugu', 'FCT (Abuja)', 'Gombe', 'Imo', 'Jigawa',
    'Kaduna', 'Kano', 'Katsina', 'Kebbi', 'Kogi', 'Kwara',
    'Lagos', 'Nasarawa', 'Niger', 'Ogun', 'Ondo', 'Osun',
    'Oyo', 'Plateau', 'Rivers', 'Sokoto', 'Taraba', 'Yobe',
    'Zamfara'
  ];

  final supabase = Supabase.instance.client;

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUserType == null || _selectedState == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select all dropdowns')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1️⃣ Create user in Supabase Auth
      final authResponse = await supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {
          'first_name': _firstNameController.text.trim(),
          'last_name': _lastNameController.text.trim(),
          'user_type': _selectedUserType,
        },
      );

      if (authResponse.user == null) throw Exception("Signup failed: User creation unsuccessful");

      // 2. Insert into public.users table
      final userData = {
        'uid': authResponse.user!.id,
        'email': _emailController.text.trim(),
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'address': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _selectedState,
        'phone_number': _phoneController.text.trim(),
        'date_of_birth': _dateController.text.isNotEmpty
            ? _dateController.text
            : null,
        'user_type': _selectedUserType,
      };

      final insertResponse = await supabase
          .from('users')
          .insert(userData)
          .select()
          .single();

      debugPrint('User profile created: $insertResponse');

      // Immediately show success message
      // 3. Show success
      setState(() => _signupSuccess = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account created successfully! Please check your email for verification.'),
          duration: Duration(seconds: 5),
        ),
      );

      // 2️⃣ Insert additional user profile into 'users' table
      try {
        await supabase.from('users').insert({
          'uid': authResponse.user!.id,
          'email': _emailController.text.trim(),
          'first_name': _firstNameController.text.trim(),
          'last_name': _lastNameController.text.trim(),
          'address': _addressController.text.trim(),
          'city': _cityController.text.trim(),
          'state': _selectedState,
          'phone_number': _phoneController.text.trim(),
          'date_of_birth': _selectedDate?.toIso8601String(),
          'user_type': _selectedUserType,
          'email_verified': false,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });

        // If we get here, the insert was successful
        debugPrint('Profile created successfully');
      } catch (e) {
        debugPrint('Error inserting profile: $e');
        // This is non-critical - user is already created
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created, but profile setup incomplete. Please complete your profile later.'),
            duration: Duration(seconds: 3),
          ),
        );
      }

      setState(() {
        _signupSuccess = true;
        _isLoading = false;
      });

    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auth error: ${e.message}')),
      );
    } on PostgrestException catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Database error: ${e.message}')),
    );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
      } finally {
        setState(() => _isLoading = false);
      }
    }

  Widget _buildTextField(TextEditingController controller, String label,
      TextInputType type, {bool isPassword = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: type,
        decoration: InputDecoration(labelText: label, border: OutlineInputBorder()),
        validator: (value) {
          if (value == null || value.isEmpty) return 'Please enter $label';
          if (label == 'Confirm Password' && value != _passwordController.text) {
            return 'Passwords do not match';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (_signupSuccess) ...[
                const Icon(Icons.mark_email_read, color: Colors.blue, size: 80),
                const SizedBox(height: 20),
                const Text(
                  'Signup Successful!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Please check your email for verification link.\nYou can now login after verification.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back to Login'),
                ),
              ] else ...[
                _buildTextField(_firstNameController, 'First Name', TextInputType.text),
                _buildTextField(_lastNameController, 'Last Name', TextInputType.text),
                _buildTextField(_emailController, 'Email', TextInputType.emailAddress),
                _buildTextField(_cityController, 'City Name', TextInputType.text),
                _buildTextField(_addressController, 'Address', TextInputType.streetAddress),
                DropdownButtonFormField<String>(
                  initialValue: _selectedState,
                  items: _nigerianStates.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _selectedState = v),
                  decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'State'),
                ),
                _buildTextField(_phoneController, 'Phone Number', TextInputType.phone),
                TextFormField(
                  controller: _dateController,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Date of Birth',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () => _selectDate(context),
                    ),
                  ),
                ),
                _buildTextField(_passwordController, 'Password', TextInputType.visiblePassword, isPassword: true),
                _buildTextField(_confirmPasswordController, 'Confirm Password', TextInputType.visiblePassword, isPassword: true),
                DropdownButtonFormField<String>(
                  initialValue: _selectedUserType,
                  items: _userTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setState(() => _selectedUserType = v),
                  decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'User Type'),
                ),
                ElevatedButton(
                  onPressed: _isLoading ? null : _submitForm,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Sign Up'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
