import 'dart:io';
import 'dart:typed_data';

import 'package:camelus/l10n/app_localizations.dart';
import 'package:camelus/presentation_layer/atoms/crop_avatar.dart';
import 'package:camelus/presentation_layer/components/responsive_center.dart';
import 'package:camelus/domain_layer/entities/onboarding_user_info.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../domain_layer/usecases/remove_image_metadata.dart';
import '../../../atoms/camer_upload.dart';
import '../../../atoms/long_button.dart';

class OnboardingPicture extends ConsumerStatefulWidget {
  final Function pictureCallback;
  final Function? onPressedBack;

  final OnboardingUserInfo signUpInfo;

  const OnboardingPicture({
    super.key,
    required this.pictureCallback,
    required this.signUpInfo,
    this.onPressedBack,
  });
  @override
  ConsumerState<OnboardingPicture> createState() => _OnboardingPictureState();
}

class _OnboardingPictureState extends ConsumerState<OnboardingPicture> {
  bool pictureSelected = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFile(
      type: FileType.image,
      dialogTitle: "select image",
    );

    if (result != null) {
      File file = File(result.path!);
      try {
        final myImage = await RemoveImageMetadata.fileToMemFile(file);

        widget.signUpInfo.picture = myImage;
        _openCropImagePopup(myImage.bytes);
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.unsupportedImageFormat),
          ),
        );
      }
    } else {
      // User canceled the picker
      return;
    }
  }

  void _openCropImagePopup(Uint8List imageData) {
    // push fullscreen widget
    Navigator.push(
      context,
      MaterialPageRoute<Uint8List>(
        builder: (context) => CropAvatar(imageData: imageData),
      ),
    ).then((value) {
      if (value != null) {
        setState(() {
          widget.signUpInfo.picture!.bytes = value;
          pictureSelected = true;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    if (widget.signUpInfo.picture != null) {
      pictureSelected = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ResponsiveCenter(
        maxWidth: 800,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (widget.onPressedBack != null)
              Padding(
                padding: const EdgeInsets.all(30),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    icon: Icon(
                      PhosphorIcons.arrowLeft,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    onPressed: () => widget.onPressedBack!(),
                  ),
                ),
              ),
            const Spacer(flex: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  AppLocalizations.of(context)!.welcome,
                  style: const TextStyle(fontSize: 20),
                ),
                const SizedBox(width: 5),
                Text(
                  widget.signUpInfo.name ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 23,
                  ),
                ),
              ],
            ),
            const Spacer(flex: 1),
            InkWell(
              borderRadius: BorderRadius.all(Radius.circular(50)),
              onTap: () {
                _pickFile();
              },
              child: widget.signUpInfo.picture == null
                  ? const CameraUpload(size: 125)
                  : ClipOval(
                      child: SizedBox.fromSize(
                        size: const Size.square(125),
                        child: Container(
                          color: Theme.of(context).colorScheme.surface,
                          child: Image.memory(widget.signUpInfo.picture!.bytes),
                        ),
                      ),
                    ),
            ),
            const Spacer(flex: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: longButton(
                  name: pictureSelected
                      ? AppLocalizations.of(context)!.next
                      : AppLocalizations.of(context)!.skip,
                  onPressed: (() {
                    widget.pictureCallback();
                  }),
                  inverted: pictureSelected,
                ),
              ),
            ),
            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }
}
