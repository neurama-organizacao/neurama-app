// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:matrix/matrix.dart';

/// Simula o evento de digitação. Room.setEphemeral não serve: cria um timer de
/// 30 s que sobra no fim do teste.
void setTyping(Room room, [List<String> userIds = const []]) {
  final event = BasicEvent(type: 'm.typing', content: {'user_ids': userIds});
  room.ephemerals['m.typing'] = event;
  // Membro desconhecido faria o SDK consultar o servidor.
  for (final userId in userIds) {
    room.setState(User(userId, membership: 'join', room: room));
  }
  room.client.onSync.add(
    SyncUpdate(
      nextBatch: '',
      rooms: RoomsUpdate(
        join: {
          room.id: JoinedRoomUpdate(ephemeral: [event]),
        },
      ),
    ),
  );
}
