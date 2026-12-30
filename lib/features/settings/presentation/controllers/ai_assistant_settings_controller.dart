import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiAssistantSettings {
  final bool masterEnabled;
  final bool autoRestockDraft;
  final bool posUpsell;
  final bool kasbonScore;
  final bool dailyBriefing;
  final int restockHorizonDays;
  final double targetMarginPct;
  final int priceRoundingStep;
  final bool copilotEnabled;

  const AiAssistantSettings({
    this.masterEnabled = true,
    this.autoRestockDraft = true,
    this.posUpsell = true,
    this.kasbonScore = true,
    this.dailyBriefing = true,
    this.restockHorizonDays = 7,
    this.targetMarginPct = 15.0,
    this.priceRoundingStep = 500,
    this.copilotEnabled = true,
  });

  double suggestSellingPrice(double costPrice) {
    if (costPrice <= 0) return 0;
    final m = targetMarginPct.clamp(0.0, 90.0) / 100.0;
    final raw = m >= 0.99 ? costPrice : costPrice / (1.0 - m);
    if (priceRoundingStep <= 0) return raw.ceilToDouble();
    return ((raw / priceRoundingStep).ceil() * priceRoundingStep).toDouble();
  }

  AiAssistantSettings copyWith({
    bool? masterEnabled,
    bool? autoRestockDraft,
    bool? posUpsell,
    bool? kasbonScore,
    bool? dailyBriefing,
    int? restockHorizonDays,
    double? targetMarginPct,
    int? priceRoundingStep,
    bool? copilotEnabled,
  }) =>
      AiAssistantSettings(
        masterEnabled: masterEnabled ?? this.masterEnabled,
        autoRestockDraft: autoRestockDraft ?? this.autoRestockDraft,
        posUpsell: posUpsell ?? this.posUpsell,
        kasbonScore: kasbonScore ?? this.kasbonScore,
        dailyBriefing: dailyBriefing ?? this.dailyBriefing,
        restockHorizonDays: restockHorizonDays ?? this.restockHorizonDays,
        targetMarginPct: targetMarginPct ?? this.targetMarginPct,
        priceRoundingStep: priceRoundingStep ?? this.priceRoundingStep,
        copilotEnabled: copilotEnabled ?? this.copilotEnabled,
      );
}

final aiAssistantSettingsProvider = StateNotifierProvider<AiAssistantSettingsNotifier, AiAssistantSettings>(
  (ref) => AiAssistantSettingsNotifier(),
);

class AiAssistantSettingsNotifier extends StateNotifier<AiAssistantSettings> {
  AiAssistantSettingsNotifier() : super(const AiAssistantSettings()) {
    _load();
  }

  static const _kMaster = 'ai_hub_master';
  static const _kRestock = 'ai_hub_restock';
  static const _kUpsell = 'ai_hub_upsell';
  static const _kKasbon = 'ai_hub_kasbon';
  static const _kBriefing = 'ai_hub_briefing';
  static const _kHorizon = 'ai_hub_horizon_days';
  static const _kTargetMargin = 'ai_hub_target_margin_pct';
  static const _kRounding = 'ai_hub_price_rounding';
  static const _kCopilot = 'ai_hub_copilot_enabled';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    state = AiAssistantSettings(
      masterEnabled: p.getBool(_kMaster) ?? true,
      autoRestockDraft: p.getBool(_kRestock) ?? true,
      posUpsell: p.getBool(_kUpsell) ?? true,
      kasbonScore: p.getBool(_kKasbon) ?? true,
      dailyBriefing: p.getBool(_kBriefing) ?? true,
      restockHorizonDays: p.getInt(_kHorizon) ?? 7,
      targetMarginPct: p.getDouble(_kTargetMargin) ?? 15.0,
      priceRoundingStep: p.getInt(_kRounding) ?? 500,
      copilotEnabled: p.getBool(_kCopilot) ?? true,
    );
  }

  Future<void> update(AiAssistantSettings Function(AiAssistantSettings current) fn) async {
    final next = fn(state);
    state = next;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kMaster, next.masterEnabled);
    await p.setBool(_kRestock, next.autoRestockDraft);
    await p.setBool(_kUpsell, next.posUpsell);
    await p.setBool(_kKasbon, next.kasbonScore);
    await p.setBool(_kBriefing, next.dailyBriefing);
    await p.setInt(_kHorizon, next.restockHorizonDays);
    await p.setDouble(_kTargetMargin, next.targetMarginPct);
    await p.setInt(_kRounding, next.priceRoundingStep);
    await p.setBool(_kCopilot, next.copilotEnabled);
  }
}
