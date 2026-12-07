import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';

void showConnectionSettingsSheet(BuildContext context) {
  final provider = context.read<GreenhouseProvider>();
  BackendMode selectedMode = provider.backendMode;
  final renderCtrl = TextEditingController(text: provider.renderBaseUrl);
  final firebaseCtrl = TextEditingController(text: provider.firebaseDbUrl);

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'ESP32 & Cloud Connection',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Switch between Demo Simulation or Live Firebase RTDB + Gemini AI + Cloudinary.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                RadioListTile<BackendMode>(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.pine,
                  value: BackendMode.demoSimulation,
                  groupValue: selectedMode,
                  title: const Text('Live Demo Simulation',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Realistic sensor drift + live Gemini AI',
                      style: TextStyle(fontSize: 11)),
                  onChanged: (v) => setState(() => selectedMode = v!),
                ),
                RadioListTile<BackendMode>(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.pine,
                  value: BackendMode.firebaseRtdbRest,
                  groupValue: selectedMode,
                  title: const Text('Firebase RTDB + Cloudinary (100% Free)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                      'Direct ESP32 sync + Firebase AI Logic + Cloudinary cam',
                      style: TextStyle(fontSize: 11)),
                  onChanged: (v) => setState(() => selectedMode = v!),
                ),
                if (selectedMode == BackendMode.firebaseRtdbRest) ...[
                  TextField(
                    controller: firebaseCtrl,
                    decoration: InputDecoration(
                      labelText: 'Firebase RTDB URL',
                      filled: true,
                      fillColor: AppColors.bgScreen,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                RadioListTile<BackendMode>(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.pine,
                  value: BackendMode.renderRestApi,
                  groupValue: selectedMode,
                  title: const Text('Custom Node.js / Render API (Optional)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Optional custom REST backend',
                      style: TextStyle(fontSize: 11)),
                  onChanged: (v) => setState(() => selectedMode = v!),
                ),
                if (selectedMode == BackendMode.renderRestApi) ...[
                  TextField(
                    controller: renderCtrl,
                    decoration: InputDecoration(
                      labelText: 'Render API Base URL',
                      filled: true,
                      fillColor: AppColors.bgScreen,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.pine,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () {
                      provider.updateBackendConfig(
                        mode: selectedMode,
                        renderUrl: renderCtrl.text,
                        firebaseUrl: firebaseCtrl.text,
                      );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text(
                      'Save Connection Settings',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
