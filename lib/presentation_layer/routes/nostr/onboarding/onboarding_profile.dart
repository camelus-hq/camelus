import 'dart:io';
import 'dart:typed_data';

import 'package:camelus/l10n/app_localizations.dart';
import 'package:camelus/presentation_layer/components/edit_profile.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../domain_layer/entities/mem_file.dart';
import '../../../../domain_layer/entities/onboarding_user_info.dart';
import '../../../../domain_layer/usecases/remove_image_metadata.dart';
import '../../../atoms/crop_avatar.dart';
import '../../../atoms/long_button.dart';
import '../../../components/responsive_center.dart';

class OnboardingProfile extends ConsumerStatefulWidget {
  final OnboardingUserInfo signUpInfo;
  final Function profileCallback;
  final Function? onPressedBack;

  const OnboardingProfile({
    super.key,
    required this.signUpInfo,
    required this.profileCallback,
    this.onPressedBack,
  });

  @override
  ConsumerState<OnboardingProfile> createState() => _OnboardingProfileState();
}

class _OnboardingProfileState extends ConsumerState<OnboardingProfile> {
  Future<MemFile?> _pickFile() async {
    final result = await FilePicker.pickFile(
      type: FileType.image,
      dialogTitle: AppLocalizations.of(context)!.selectImage,
    );

    if (result != null) {
      File file = File(result.path!);
      try {
        final myImage = await RemoveImageMetadata.fileToMemFile(file);

        return myImage;
      } catch (e) {
        if (!mounted) return null;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.unsupportedImageFormat),
          ),
        );
      }
      return null;
    } else {
      return null;
    }
  }

  void _openCropImagePopup({
    required Uint8List imageData,
    required Function(Uint8List) callback,
    double aspectRatio = 1,
    bool roundUi = true,
  }) {
    // push fullscreen widget
    Navigator.push(
      context,
      MaterialPageRoute<Uint8List>(
        builder: (context) => CropAvatar(
          roundUi: roundUi,
          aspectRatio: aspectRatio,
          imageData: imageData,
        ),
      ),
    ).then((value) {
      if (value != null) {
        callback(value);
      }
    });
  }

  /// pick a new picture and crop
  Future<void> _onClickPicture() async {
    final file = await _pickFile();
    if (file == null) return;

    _openCropImagePopup(
      imageData: file.bytes,
      callback: (croppedData) => {
        setState(() {
          widget.signUpInfo.picture = MemFile(
            bytes: croppedData,
            mimeType: file.mimeType,
            name: file.name,
          );
        }),
      },
    );
  }

  /// pick a new banner and crop
  Future<void> _onClickBanner() async {
    final file = await _pickFile();
    if (file == null) return;

    _openCropImagePopup(
      aspectRatio: 16 / 6,
      imageData: file.bytes,
      roundUi: false,
      callback: (croppedData) => {
        setState(() {
          widget.signUpInfo.banner = MemFile(
            bytes: croppedData,
            mimeType: file.mimeType,
            name: file.name,
          );
        }),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 800,
          child: Stack(
            children: [
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 80),
                  child: Column(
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
                      EditProfile(
                        initialName: widget.signUpInfo.name ?? '',
                        onNameChanged: (value) {
                          widget.signUpInfo.name = value;
                        },
                        initialPicture: widget.signUpInfo.picture?.bytes,
                        pictureCallback: () => _onClickPicture(),
                        initialBanner: widget.signUpInfo.banner?.bytes,
                        bannerCallback: () => _onClickBanner(),
                        initialAbout: widget.signUpInfo.about ?? '',
                        onAboutChanged: (value) {
                          widget.signUpInfo.about = value;
                        },
                        initialPronouns: widget.signUpInfo.pronouns ?? '',
                        onPronounsChanged: (value) {
                          widget.signUpInfo.pronouns = value;
                        },
                        initialNip05: widget.signUpInfo.nip05 ?? '',
                        onNip05Changed: (value) {
                          widget.signUpInfo.nip05 = value;
                        },
                        initialWebsite: widget.signUpInfo.website ?? '',
                        onWebsiteChanged: (value) {
                          widget.signUpInfo.website = value;
                        },
                        initialLud06: widget.signUpInfo.lud06,
                        onLud06Changed: (value) {
                          widget.signUpInfo.lud06 = value;
                        },
                        initialLud16: widget.signUpInfo.lud16,
                        onLud16Changed: (value) {
                          widget.signUpInfo.lud16 = value;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.surface
                            .withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: longButton(
                      name: AppLocalizations.of(context)!.next,
                      onPressed: (() {
                        FocusScope.of(context).unfocus();
                        widget.profileCallback();
                      }),
                      inverted: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
