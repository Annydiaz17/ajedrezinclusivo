/// Estado de sincronización de un movimiento local hacia Express.
enum MoveSyncStatus { pending, syncing, synced, failed }

extension MoveSyncStatusLabel on MoveSyncStatus {
  String get label => switch (this) {
        MoveSyncStatus.pending => 'Pendiente',
        MoveSyncStatus.syncing => 'Sincronizando',
        MoveSyncStatus.synced => 'Sincronizado',
        MoveSyncStatus.failed => 'No sincronizado',
      };
}
