enum SubscriptionTier {
  free,
  standard,
  vip;

  static SubscriptionTier fromStorage(String? raw) {
    switch ((raw ?? 'free').toLowerCase().trim()) {
      case 'standard':
        return SubscriptionTier.standard;
      case 'vip':
      case 'luxury': // backward-compatible alias
        return SubscriptionTier.vip;
      default:
        return SubscriptionTier.free;
    }
  }

  String get storageValue => name;
}
