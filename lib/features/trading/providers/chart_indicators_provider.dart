import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/indicator_settings_model.dart';

/// Which indicators are switched on for the chart.
///
/// Held in a provider (not inside the chart widget) so the choice survives
/// changing interval and is shared between the chart on the detail page and the
/// full-screen chart: switch RSI on in one and it is on in the other. It lives
/// for the app session; it is not saved to the device.
final chartIndicatorsProvider =
    StateProvider<IndicatorSettings>((ref) => const IndicatorSettings());
