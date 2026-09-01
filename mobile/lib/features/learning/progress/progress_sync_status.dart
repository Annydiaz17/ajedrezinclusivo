/// Estado de sincronización del progreso educativo local ↔ Express.
enum ProgressSyncStatus { synced, pending, syncing, error }

extension ProgressSyncStatusLabel on ProgressSyncStatus {
  String get label => switch (this) {
        ProgressSyncStatus.synced => 'Sincronizado',
        ProgressSyncStatus.pending => 'Pendiente de sincronización',
        ProgressSyncStatus.syncing => 'Sincronizando',
        ProgressSyncStatus.error => 'Sin conexión',
      };

  static ProgressSyncStatus fromName(String? value) {
    return switch (value) {
      'synced' => ProgressSyncStatus.synced,
      'syncing' => ProgressSyncStatus.syncing,
      'error' => ProgressSyncStatus.error,
      _ => ProgressSyncStatus.pending,
    };
  }
}
