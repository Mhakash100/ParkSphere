import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/status_badge.dart';

class ProfileSettingsScreen extends StatelessWidget {
  const ProfileSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.18),
                      child: Text(
                        (user?.name.isNotEmpty == true) ? user!.name[0].toUpperCase() : 'U',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user?.name ?? 'Authenticated User', style: AppTypography.headlineLarge),
                          const SizedBox(height: 4),
                          Text(user?.email ?? '', style: AppTypography.bodyMedium),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StatusBadge(status: user?.role ?? auth.role, icon: Icons.verified_user_outlined),
                              StatusBadge(status: user?.status ?? 'APPROVED'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Account & Workspace Metadata', style: AppTypography.headlineMedium),
                    const SizedBox(height: 4),
                    const Text(
                      'Verified identity attributes synchronized with the ParkSphere backend.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    _InfoRow(label: 'User ID', value: '#${user?.id ?? '—'}'),
                    const Divider(height: 24),
                    _InfoRow(label: 'Full Name', value: user?.name ?? '—'),
                    const Divider(height: 24),
                    _InfoRow(label: 'Email Address', value: user?.email ?? '—'),
                    const Divider(height: 24),
                    _InfoRow(label: 'Phone Number', value: (user?.phone.isNotEmpty == true) ? user!.phone : 'Not provided'),
                    const Divider(height: 24),
                    _InfoRow(label: 'Assigned Role', value: user?.roleDisplayName ?? auth.role),
                    if (user?.companyId != null) ...[
                      const Divider(height: 24),
                      _InfoRow(label: 'Company Workspace ID', value: 'Company #${user!.companyId}'),
                    ],
                    if (user?.locationId != null) ...[
                      const Divider(height: 24),
                      _InfoRow(label: 'Assigned Location ID', value: 'Hub #${user!.locationId}'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Session & API Security', style: AppTypography.headlineMedium),
                    const SizedBox(height: 16),
                    const _InfoRow(label: 'Backend API Endpoint', value: ApiService.baseUrl),
                    const Divider(height: 24),
                    const _InfoRow(label: 'Authentication Scheme', value: 'Bearer JWT (Stateless)'),
                    const Divider(height: 24),
                    const _InfoRow(label: 'Billing Currency', value: 'Bangladeshi Taka (৳ BDT)'),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => auth.logout(),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Sign Out of ParkSphere'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMedium),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            style: AppTypography.titleMedium.copyWith(fontSize: 14),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
