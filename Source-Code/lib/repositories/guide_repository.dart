import '../models/guide_tip.dart';

/// Contract for loading guide content.
abstract interface class GuideRepository {
  List<GuideTip> getTips();
}

/// Default offline [GuideRepository] containing starter harvesting tips.
class StaticGuideRepository implements GuideRepository {
  const StaticGuideRepository();

  static const List<GuideTip> _tips = [
    GuideTip(
      id: 'first-flush',
      title: 'Use a first-flush diverter',
      description:
          'Divert the initial minutes of roof runoff to keep dust and debris out of storage tanks.',
    ),
    GuideTip(
      id: 'gutter-maintenance',
      title: 'Clean gutters before monsoon',
      description:
          'Clear leaves and blockages regularly so collection efficiency stays high.',
    ),
    GuideTip(
      id: 'tank-cover',
      title: 'Keep storage tanks sealed',
      description:
          'Cover inlets with fine mesh screens to block sunlight, insects, and contamination.',
    ),
  ];

  @override
  List<GuideTip> getTips() => _tips;
}
