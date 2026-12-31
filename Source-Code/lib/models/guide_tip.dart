/// Immutable guide tip displayed on the Water Guide screen.
class GuideTip {
  const GuideTip({
    required this.id,
    required this.title,
    required this.description,
  });

  final String id;
  final String title;
  final String description;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GuideTip &&
            other.id == id &&
            other.title == title &&
            other.description == description;
  }

  @override
  int get hashCode => Object.hash(id, title, description);
}
