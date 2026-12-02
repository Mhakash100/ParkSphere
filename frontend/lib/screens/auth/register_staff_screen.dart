import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/constants.dart';
import '../../widgets/brand_logo.dart';

class RegisterStaffScreen extends StatefulWidget {
  const RegisterStaffScreen({super.key});

  @override
  State<RegisterStaffScreen> createState() => _RegisterStaffScreenState();
}

class _RegisterStaffScreenState extends State<RegisterStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  String _role = 'COMPANY_ADMIN';

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  final _companyNameCtrl = TextEditingController();
  final _companyAddrCtrl = TextEditingController();
  String? _companyCity;

  final _carSpacesCtrl = TextEditingController(text: '10');
  final _bikeSpacesCtrl = TextEditingController(text: '10');
  final _suvSpacesCtrl = TextEditingController(text: '5');
  final _vanSpacesCtrl = TextEditingController(text: '2');
  final _otherSpacesCtrl = TextEditingController(text: '2');

  final _carRateCtrl = TextEditingController(text: '2.0');
  final _bikeRateCtrl = TextEditingController(text: '1.0');
  final _suvRateCtrl = TextEditingController(text: '3.0');
  final _vanRateCtrl = TextEditingController(text: '3.5');
  final _otherRateCtrl = TextEditingController(text: '2.5');

  List<dynamic> _companies = [];
  List<dynamic> _locations = [];
  int? _selectedCompanyId;
  int? _selectedLocationId;
  bool _loading = false;
  bool _obscure = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCompanies();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _companyNameCtrl.dispose();
    _companyAddrCtrl.dispose();
    _carSpacesCtrl.dispose();
    _bikeSpacesCtrl.dispose();
    _suvSpacesCtrl.dispose();
    _vanSpacesCtrl.dispose();
    _otherSpacesCtrl.dispose();
    _carRateCtrl.dispose();
    _bikeRateCtrl.dispose();
    _suvRateCtrl.dispose();
    _vanRateCtrl.dispose();
    _otherRateCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCompanies() async {
    try {
      final list = await ApiService.get('/public/companies', auth: false);
      if (mounted && list is List) {
        setState(() {
          _companies = list;
          if (_companies.isNotEmpty) {
            _selectedCompanyId = int.tryParse(_companies[0]['id'].toString());
          }
        });
        if (_selectedCompanyId != null) {
          _loadLocations(_selectedCompanyId!);
        }
      }
    } catch (_) {}
  }

  Future<void> _loadLocations(int companyId) async {
    try {
      final list = await ApiService.get('/public/locations/$companyId', auth: false);
      if (mounted && list is List) {
        setState(() {
          _locations = list;
          _selectedLocationId = _locations.isNotEmpty
              ? int.tryParse(_locations[0]['id'].toString())
              : null;
        });
      }
    } catch (_) {}
  }

  int get _totalSpaces {
    return (int.tryParse(_carSpacesCtrl.text) ?? 0) +
        (int.tryParse(_bikeSpacesCtrl.text) ?? 0) +
        (int.tryParse(_suvSpacesCtrl.text) ?? 0) +
        (int.tryParse(_vanSpacesCtrl.text) ?? 0) +
        (int.tryParse(_otherSpacesCtrl.text) ?? 0);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_role == 'COMPANY_ADMIN' && (_companyCity == null || _companyCity!.isEmpty)) {
      setState(() => _errorMessage = 'Please select the company city/location.');
      return;
    }
    if (_role != 'COMPANY_ADMIN' && _selectedCompanyId == null) {
      setState(() => _errorMessage = 'Please select an approved company to join.');
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final payload = <String, dynamic>{
        'role': _role,
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'password': _passCtrl.text.trim(),
      };
      if (_role == 'COMPANY_ADMIN') {
        payload['companyName'] = _companyNameCtrl.text.trim();
        payload['companyAddress'] = _companyAddrCtrl.text.trim();
        payload['companyCity'] = _companyCity!;
        payload['carSpaces'] = int.tryParse(_carSpacesCtrl.text) ?? 0;
        payload['motorcycleSpaces'] = int.tryParse(_bikeSpacesCtrl.text) ?? 0;
        payload['suvSpaces'] = int.tryParse(_suvSpacesCtrl.text) ?? 0;
        payload['vanSpaces'] = int.tryParse(_vanSpacesCtrl.text) ?? 0;
        payload['otherSpaces'] = int.tryParse(_otherSpacesCtrl.text) ?? 0;
        payload['carPerMinRate'] = double.tryParse(_carRateCtrl.text) ?? 2.0;
        payload['motorcyclePerMinRate'] = double.tryParse(_bikeRateCtrl.text) ?? 1.0;
        payload['suvPerMinRate'] = double.tryParse(_suvRateCtrl.text) ?? 3.0;
        payload['vanPerMinRate'] = double.tryParse(_vanRateCtrl.text) ?? 3.5;
        payload['otherPerMinRate'] = double.tryParse(_otherRateCtrl.text) ?? 2.5;
      } else {
        payload['companyId'] = _selectedCompanyId;
        if (_selectedLocationId != null) {
          payload['locationId'] = _selectedLocationId;
        }
      }

      final res = await ApiService.post('/auth/register-staff', payload, auth: false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message']?.toString() ?? 'Registration submitted!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _spaceRow(String label, TextEditingController spaceCtrl, TextEditingController rateCtrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: spaceCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: '$label Spaces'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: rateCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Rate (৳/min)'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Enterprise & Staff Onboarding'),
        bottom: const PreferredSize(preferredSize: Size.fromHeight(1), child: Divider(height: 1)),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ParkSphereLogo(iconSize: 34),
                    const SizedBox(height: 18),
                    const Text('Register Organization or Staff', style: AppTypography.headlineLarge),
                    const SizedBox(height: 6),
                    const Text(
                      'Onboard a new parking facility as a Company Admin, or request staff access as a Manager or Worker.',
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: 20),
                    if (_errorMessage != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
                        ),
                        child: Text(_errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                      ),
                      const SizedBox(height: 16),
                    ],
                    DropdownButtonFormField<String>(
                      initialValue: _role,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(
                        labelText: 'Account Role',
                        prefixIcon: Icon(Icons.badge_outlined, size: 20),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'COMPANY_ADMIN', child: Text('Company Admin (Create New Company)')),
                        DropdownMenuItem(value: 'MANAGER', child: Text('Parking Manager (Requires Approval)')),
                        DropdownMenuItem(value: 'WORKER', child: Text('Parking Worker (Requires Approval)')),
                      ],
                      onChanged: (v) => setState(() => _role = v!),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Full name is required' : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                            ),
                            validator: (v) => (v == null || !v.contains('@')) ? 'Valid email required' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone Number',
                              prefixIcon: Icon(Icons.phone_outlined, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Password (8+ chars, not numbers only)',
                        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) {
                        final p = v?.trim() ?? '';
                        if (p.length < 8 || RegExp(r'^\d+$').hasMatch(p)) {
                          return 'Minimum 8 characters and not numbers only';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    if (_role == 'COMPANY_ADMIN') ...[
                      const Divider(),
                      const SizedBox(height: 16),
                      const Text('Company & Parking Capacity Setup', style: AppTypography.titleMedium),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _companyNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Company Name',
                          prefixIcon: Icon(Icons.business_outlined, size: 20),
                        ),
                        validator: (v) => (_role == 'COMPANY_ADMIN' && (v == null || v.trim().isEmpty))
                            ? 'Company name is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _companyAddrCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Facility Street Address',
                          prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                        ),
                        validator: (v) => (_role == 'COMPANY_ADMIN' && (v == null || v.trim().isEmpty))
                            ? 'Company address is required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _companyCity,
                        dropdownColor: AppColors.surfaceElevated,
                        decoration: const InputDecoration(
                          labelText: 'City / Location',
                          prefixIcon: Icon(Icons.map_outlined, size: 20),
                        ),
                        items: AppFormatters.bangladeshCities
                            .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                            .toList(),
                        onChanged: (value) => setState(() => _companyCity = value),
                      ),
                      const SizedBox(height: 16),
                      const Text('Initial Slot Allocation & Per-Minute Tariff (৳)', style: AppTypography.bodyMedium),
                      const SizedBox(height: 10),
                      _spaceRow('Car', _carSpacesCtrl, _carRateCtrl),
                      _spaceRow('Motorcycle', _bikeSpacesCtrl, _bikeRateCtrl),
                      _spaceRow('SUV', _suvSpacesCtrl, _suvRateCtrl),
                      _spaceRow('Van', _vanSpacesCtrl, _vanRateCtrl),
                      _spaceRow('Other', _otherSpacesCtrl, _otherRateCtrl),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Initial Parking Spaces:', style: AppTypography.bodyMedium),
                            Text(
                              '$_totalSpaces Slots',
                              style: AppTypography.titleMedium.copyWith(color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      DropdownButtonFormField<int>(
                        initialValue: _selectedCompanyId,
                        dropdownColor: AppColors.surfaceElevated,
                        decoration: const InputDecoration(
                          labelText: 'Select Company',
                          prefixIcon: Icon(Icons.business_outlined, size: 20),
                        ),
                        items: _companies.map<DropdownMenuItem<int>>((c) {
                          return DropdownMenuItem<int>(
                            value: int.tryParse(c['id'].toString()),
                            child: Text(c['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setState(() => _selectedCompanyId = v);
                          if (v != null) _loadLocations(v);
                        },
                      ),
                      if (_locations.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: _selectedLocationId,
                          dropdownColor: AppColors.surfaceElevated,
                          decoration: const InputDecoration(
                            labelText: 'Select Assigned Hub / Location',
                            prefixIcon: Icon(Icons.pin_drop_outlined, size: 20),
                          ),
                          items: _locations.map<DropdownMenuItem<int>>((l) {
                            return DropdownMenuItem<int>(
                              value: int.tryParse(l['id'].toString()),
                              child: Text('${l['name']} (${l['city']})'),
                            );
                          }).toList(),
                          onChanged: (v) => setState(() => _selectedLocationId = v),
                        ),
                      ],
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              )
                            : const Text('Submit Registration'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
