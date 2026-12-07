import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../providers/greenhouse_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/botanical_card.dart';
import '../widgets/botanical_orb.dart';

class PlantAiScreen extends StatefulWidget {
  const PlantAiScreen({super.key});

  @override
  State<PlantAiScreen> createState() => _PlantAiScreenState();
}

class _PlantAiScreenState extends State<PlantAiScreen> {
  final TextEditingController _chatCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _flashVisible = false;

  @override
  void dispose() {
    _chatCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLeafPhoto(GreenhouseProvider p) async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    p.setCustomLeafImage(bytes);
  }

  Future<void> _triggerFlashCapture(GreenhouseProvider p) async {
    setState(() => _flashVisible = true);
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (mounted) setState(() => _flashVisible = false);
    await p.captureEspSnapshot();
  }

  Widget _buildNoCameraDataPlaceholder() {
    return Container(
      color: const Color(0xFFF3F4F6),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.videocam_off_outlined,
            size: 38,
            color: Color(0xFF9CA3AF),
          ),
          SizedBox(height: 10),
          Text(
            'No Data',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'ESP32-CAM not connected.\nConnect camera or tap Upload to analyze a leaf.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<GreenhouseProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + ESP-CAM / Plant AI subview switcher
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plant AI Vision',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  Text(
                    'ESP32-CAM • Gemini API Model',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.emerald,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.pillBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    _SubViewPill(
                      label: 'ESP-CAM',
                      active: !p.isAiChatView,
                      onTap: () => p.setAiChatView(false),
                    ),
                    _SubViewPill(
                      label: 'Plant AI',
                      active: p.isAiChatView,
                      onTap: () => p.setAiChatView(true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (!p.isAiChatView) _buildEspCamView(p) else _buildAiChatView(p),
        ],
      ),
    );
  }

  Widget _buildEspCamView(GreenhouseProvider p) {
    final diag = p.diagnosis;
    final ts = DateFormat('HH:mm:ss').format(p.camTimestamp);
    final bool isDemoMode = p.backendMode == BackendMode.demoSimulation;
    final bool hasCustomImage =
        p.activeCamPreset == 'custom' && p.customLeafBytes != null;
    final bool hasLiveCamUrl =
        p.liveCameraUrl != null && p.liveCameraUrl!.isNotEmpty;
    final bool isCamOfflineNoData =
        !isDemoMode && !hasCustomImage && !hasLiveCamUrl;

    Widget cameraImage;
    if (hasCustomImage) {
      cameraImage = Image.memory(p.customLeafBytes!, fit: BoxFit.cover);
    } else if (hasLiveCamUrl) {
      cameraImage = Image.network(
        p.liveCameraUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => isDemoMode
            ? Image.asset('assets/images/cam_blight.jpg', fit: BoxFit.cover)
            : _buildNoCameraDataPlaceholder(),
      );
    } else if (!isDemoMode) {
      cameraImage = _buildNoCameraDataPlaceholder();
    } else if (p.activeCamPreset == 'healthy') {
      cameraImage =
          Image.asset('assets/images/cam_healthy.jpg', fit: BoxFit.cover);
    } else {
      cameraImage =
          Image.asset('assets/images/cam_blight.jpg', fit: BoxFit.cover);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Upload Row
        Row(
          children: [
            GestureDetector(
              onTap: () => _pickLeafPhoto(p),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.upload_rounded, size: 14, color: AppColors.pine),
                    SizedBox(width: 4),
                    Text(
                      'Upload',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.pine,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Live ESP32-CAM Viewport Card
        BotanicalCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      cameraImage,
                      // Reticle frame (only when an image is visible)
                      if (!isCamOfflineNoData)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.28),
                              ),
                            ),
                          ),
                        ),
                      // Flash overlay
                      IgnorePointer(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 160),
                          opacity: _flashVisible ? 0.85 : 0.0,
                          child: Container(color: Colors.white),
                        ),
                      ),
                      // Scanning overlay
                      if (p.isAnalyzing)
                        Container(
                          color: AppColors.pine.withOpacity(0.35),
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(
                            color: AppColors.emeraldLight,
                          ),
                        ),
                      // HUD top row
                      Positioned(
                        top: 10,
                        left: 10,
                        right: 10,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 7,
                                    color: isCamOfflineNoData
                                        ? AppColors.alertDot
                                        : const Color(0xFFFFFFFF),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    hasCustomImage
                                        ? 'UPLOADED PHOTO'
                                        : isCamOfflineNoData
                                            ? 'ESP32-CAM OFFLINE'
                                            : 'ESP32-CAM LIVE',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isCamOfflineNoData ? '--:--:--' : ts,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontFamily: 'monospace',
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
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFF3F4F6),
                      foregroundColor: AppColors.pine,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: () => _triggerFlashCapture(p),
                    icon: const Icon(Icons.camera_alt_outlined, size: 17),
                    label: const Text(
                      'Capture',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.pine,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: (p.isAnalyzing || isCamOfflineNoData)
                          ? null
                          : p.analyzeWithGemini,
                      icon: const Icon(Icons.auto_awesome,
                          size: 16, color: Color(0xFFE2EEFF)),
                      label: Text(
                        p.isAnalyzing
                            ? 'Analyzing via Gemini API...'
                            : 'Analyze with Gemini AI',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Gemini AI Diagnosis Result Card
        BotanicalCard(
          child: isCamOfflineNoData
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.auto_awesome_outlined,
                            size: 26, color: Color(0xFF9CA3AF)),
                        SizedBox(height: 6),
                        Text(
                          'No Diagnosis Data',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Waiting for ESP32-CAM snapshot or uploaded leaf photo.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.auto_awesome,
                                      size: 14, color: AppColors.emerald),
                                  SizedBox(width: 5),
                                  Text(
                                    'Gemini Vision Diagnosis',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                diag.diseaseName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: diag.isHealthy
                                ? AppColors.badgeOkBg
                                : AppColors.badgeWarnBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            diag.severityBadge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: diag.isHealthy
                                  ? AppColors.badgeOkFg
                                  : AppColors.badgeWarnFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      diag.summary,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF525866),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.sageSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.emerald.withOpacity(0.18)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SUGGESTED SOLUTIONS',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: AppColors.pine,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...diag.solutions.map(
                            (sol) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(
                                        top: 5, right: 8),
                                    decoration: const BoxDecoration(
                                      color: AppColors.emerald,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      sol,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF0F1115),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildAiChatView(GreenhouseProvider p) {
    return Column(
      children: [
        BotanicalCard(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6F7F9), Colors.white],
          ),
          child: Column(
            children: [
              const BotanicalOrb(),
              const SizedBox(height: 6),
              const Text(
                'Plant AI',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Here to help\nyour plants thrive.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ask about your live greenhouse readings, NPK balance, or disease prevention.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _PromptChip('Check live health',
                      () => p.sendPlantAiPrompt('Check my live sensor health')),
                  _PromptChip('NPK advice',
                      () => p.sendPlantAiPrompt('Is my NPK balance good?')),
                  _PromptChip('Stop early blight',
                      () => p.sendPlantAiPrompt('How to stop early blight?')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Chat Messages
        ...p.chatHistory.map(
          (msg) => Align(
            alignment:
                msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              constraints: const BoxConstraints(maxWidth: 300),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: msg.isUser ? AppColors.pine : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
                  bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                ),
                border: msg.isUser
                    ? null
                    : Border.all(color: AppColors.pine.withOpacity(0.08)),
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: msg.isUser ? Colors.white : AppColors.textMain,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Bottom Input Dock
        BotanicalCard(
          borderRadius: 999,
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Ask Plant AI anything...',
                    hintStyle:
                        TextStyle(fontSize: 13, color: Color(0xFFA3A9B5)),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onSubmitted: (val) {
                    p.sendPlantAiPrompt(val);
                    _chatCtrl.clear();
                  },
                ),
              ),
              GestureDetector(
                onTap: () {
                  p.sendPlantAiPrompt(_chatCtrl.text);
                  _chatCtrl.clear();
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.pine,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_upward_rounded,
                      size: 18, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubViewPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SubViewPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.pine : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF7A808C),
          ),
        ),
      ),
    );
  }
}

class _PromptChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PromptChip(this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.pine,
          ),
        ),
      ),
    );
  }
}