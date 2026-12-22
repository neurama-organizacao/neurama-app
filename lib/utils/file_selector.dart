// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:file_picker/file_picker.dart';
import 'package:file_selector/file_selector.dart' show XFile;
import 'package:fluffychat/utils/platform_infos.dart';
import 'package:fluffychat/widgets/app_lock.dart';
import 'package:fluffychat/widgets/future_loading_dialog.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;

Future<List<XFile>> selectFiles(
  BuildContext context, {
  String? title,
  FileType type = FileType.any,
  bool allowMultiple = false,
}) async {
  final result = await AppLock.of(context).pauseWhile(
    showFutureLoadingDialog(
      context: context,
      future: () async {
        // file_picker_darwin 1.0.1 requests UTType.item from PHPicker and
        // copies Live Photo .pvt bundles verbatim as directories, causing
        // FileSystemException (errno 21) when read. image_picker_ios resolves
        // UTType.image/UTType.movie directly into regular files.
        if (PlatformInfos.isIOS &&
            (type == FileType.media || type == FileType.image)) {
          return _pickIosGallery(type: type, allowMultiple: allowMultiple);
        }
        if (allowMultiple) {
          final result = await FilePicker.pickFiles(
            type: type,
            dialogTitle: title,
          );
          return result.map((file) => file.xFile).toList();
        }
        final result = await FilePicker.pickFile(
          type: type,
          dialogTitle: title,
        );
        return [?result?.xFile];
      },
    ),
  );
  return result.result ?? [];
}

Future<List<XFile>> _pickIosGallery({
  required FileType type,
  required bool allowMultiple,
}) async {
  final picker = ImagePicker();
  if (type == FileType.image) {
    if (allowMultiple) return picker.pickMultiImage();
    final file = await picker.pickImage(source: ImageSource.gallery);
    return file == null ? [] : [file];
  }
  if (allowMultiple) return picker.pickMultipleMedia();
  final file = await picker.pickMedia();
  return file == null ? [] : [file];
}
