import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/onboarding_provider.dart';
import 'onboarding_done.dart';
import 'onboarding_invited_by.dart';
import 'onboarding_login.dart';
import 'onboarding_login_amber.dart';
import 'onboarding_login_bunker.dart';
import 'onboarding_login_extension.dart';
import 'onboarding_login_select.dart';
import 'onboarding_name.dart';
import 'onboarding_page01.dart';
import 'onboarding_picture.dart';
import 'onboarding_profile.dart';
import 'onboarding_starter_pack.dart';

class NostrOnboarding extends ConsumerStatefulWidget {
  const NostrOnboarding({super.key});

  @override
  ConsumerState<NostrOnboarding> createState() => _NostrOnboardingState();
}

class _NostrOnboardingState extends ConsumerState<NostrOnboarding>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late TabController _loginTabController;

  final PageController _horizontalPageController = PageController(
    initialPage: 1,
    keepPage: true,
  );
  bool horizontalScrollLock = false;
  bool pageLock = false;

  bool pageLockLogin = false;

  void _setupTabLiseners() {
    // listen to changes of tabs
    _tabController.addListener(() {
      if (_tabController.index >= 1) {
        setState(() {
          horizontalScrollLock = true;
        });
      } else {
        setState(() {
          horizontalScrollLock = false;
        });
      }

      if (_tabController.index == 4 || _tabController.index == 5) {
        //todo: check implications
        // setState(() {
        //   pageLock = true;
        // });
      } else {
        setState(() {
          pageLock = false;
        });
      }
      if (_tabController.index != 1) {
        FocusScope.of(context).unfocus();
      }
    });

    _loginTabController.addListener(() {
      if (_loginTabController.index == 1) {
        setState(() {
          horizontalScrollLock = true;
        });
      } else {
        setState(() {
          horizontalScrollLock = false;
        });
      }
    });
  }

  void _navigateToLogin() {
    _horizontalPageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, initialIndex: 0, vsync: this);

    _loginTabController = TabController(
      length: 5,
      initialIndex: 0,
      vsync: this,
    );

    _setupTabLiseners();
  }

  void _nextTab() {
    _tabController.animateTo(
      _tabController.index + 1,
      curve: Curves.easeInOut,
      duration: const Duration(milliseconds: 500),
    );
  }

  void _previousTab() {
    _tabController.animateTo(
      _tabController.index - 1,
      curve: Curves.easeInOut,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signUpInfo = ref.watch(onboardingProvider).signUpInfo;

    return SafeArea(
      child: PageView(
        controller: _horizontalPageController,
        scrollDirection: Axis.vertical,
        physics: horizontalScrollLock
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        children: [
          TabBarView(
            controller: _loginTabController,
            physics: pageLockLogin
                ? const NeverScrollableScrollPhysics()
                : null,
            children: [
              OnboardingLoginSelectPage(
                onPressedAmberLogin: () {
                  _loginTabController.animateTo(
                    2,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
                onPressedSeedPhraseLogin: () {
                  _loginTabController.animateTo(
                    1,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
                onPressedBunkerLogin: () {
                  _loginTabController.animateTo(
                    3,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
                onPressedExtensionLogin: () {
                  _loginTabController.animateTo(
                    4,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
                onPressedBack: () {
                  _horizontalPageController.animateToPage(
                    1,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
              ),
              OnboardingLoginPage(
                onPressedBack: () {
                  _loginTabController.animateTo(
                    0,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
              ),
              OnboardingLoginAmberPage(
                onPressedBack: () {
                  _loginTabController.animateTo(
                    0,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
              ),
              OnboardingLoginBunkerPage(
                onPressedBack: () {
                  _loginTabController.animateTo(
                    0,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
              ),
              OnboardingLoginExtensionPage(
                onPressedBack: () {
                  _loginTabController.animateTo(
                    0,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
              ),
            ],
          ),
          TabBarView(
            controller: _tabController,
            physics: pageLock ? const NeverScrollableScrollPhysics() : null,
            children: [
              if (signUpInfo.invitedByPubkey == null)
                OnboardingPage01(
                  loginCallback: _navigateToLogin,
                  registerCallback: () {
                    _tabController.animateTo(
                      1,
                      curve: Curves.easeInOut,
                      duration: const Duration(milliseconds: 500),
                    );
                  },
                ),
              if (signUpInfo.invitedByPubkey != null)
                OnboardingInvitedBy(
                  nextCallback: () {
                    _nextTab();
                  },
                  userInfo: signUpInfo,
                  invitedByPubkey: signUpInfo.invitedByPubkey!,
                  listName: signUpInfo.listName!,
                  listPubkey: signUpInfo.listPubkey!,
                ),
              OnboardingName(
                userInfo: signUpInfo,
                submitCallback: (_) {
                  _nextTab();
                },
                onPressedBack: () {
                  _tabController.animateTo(
                    0,
                    curve: Curves.easeInOut,
                    duration: const Duration(milliseconds: 500),
                  );
                },
              ),
              OnboardingPicture(
                pictureCallback: () {
                  _nextTab();
                },
                onPressedBack: _previousTab,
                signUpInfo: signUpInfo,
              ),
              OnboardingProfile(
                profileCallback: () {
                  _nextTab();
                },
                onPressedBack: _previousTab,
                signUpInfo: signUpInfo,
              ),
              OnboardingStarterPack(
                invitedByPubkey: signUpInfo.invitedByPubkey,
                submitCallback: (followPubkeys) {
                  signUpInfo.followPubkeys = followPubkeys;
                  _nextTab();
                },
                onPressedBack: _previousTab,
                userInfo: signUpInfo,
              ),
              // OnboardingFollowGraph(
              //   submitCallback: (followPubkeys) {
              //     signUpInfo.followPubkeys = followPubkeys;
              //     _nextTab();
              //   },
              //   userInfo: signUpInfo,
              // ),
              OnboardingDone(
                submitCallback: () {},
                onPressedBack: _previousTab,
                userInfo: signUpInfo,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
