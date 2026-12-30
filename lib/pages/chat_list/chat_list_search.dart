// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:matrix/matrix.dart';

List<Room> filterRoomsByName(
  List<Room> rooms,
  String query,
  MatrixLocalizations i18n,
) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return rooms;
  return rooms
      .where(
        (room) =>
            room.getLocalizedDisplayname(i18n).toLowerCase().contains(needle),
      )
      .toList();
}

enum ChatSearchStatus { none, loading, failed, nothingFound }

ChatSearchStatus chatSearchStatus({
  required String query,
  required bool hasResults,
  required bool isPending,
  required bool hasFailed,
}) {
  if (query.trim().isEmpty || hasResults) return ChatSearchStatus.none;
  if (isPending) return ChatSearchStatus.loading;
  if (hasFailed) return ChatSearchStatus.failed;
  return ChatSearchStatus.nothingFound;
}
