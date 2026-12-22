import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:madebyhands/core/constants/image_upload.dart';
import 'package:madebyhands/features/auth/domain/entities/user_entity.dart';
import 'package:madebyhands/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:madebyhands/features/auth/presentation/widgets/account_switch_confirmation.dart';
import 'package:madebyhands/features/buyer/presentation/widgets/buyer_background.dart';
import 'package:madebyhands/features/creator/domain/entities/creator_profile.dart';
import 'package:madebyhands/features/creator/presentation/bloc/creator_bloc.dart';
import 'package:madebyhands/features/creator/presentation/models/creator_onboarding_draft.dart';
import 'package:madebyhands/features/creator/presentation/widgets/creator_image_crop_dialog.dart';

class CreatorOnboardingPage extends StatefulWidget {
  final UserEntity user;
  final CreatorProfile? existingProfile;

  const CreatorOnboardingPage({
    super.key,
    required this.user,
    this.existingProfile,
  });

  @override
  State<CreatorOnboardingPage> createState() => _CreatorOnboardingPageState();
}

class _CreatorOnboardingPageState extends State<CreatorOnboardingPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();
  final _socialController = TextEditingController();
  final _storyController = TextEditingController();

  File? _profileImage;
  final List<File> _portfolioImages = [];
  final List<String> _existingPortfolioUrls = [];

  final List<File> _exhibitionImages = [];
  final List<String> _existingExhibitionPictureUrls = [];
  static const int _maxExhibitionPictures = 10;

  int get _totalExhibitionPictures =>
      _existingExhibitionPictureUrls.length + _exhibitionImages.length;

  String? _selectedState;

  static const List<String> _indianStatesAndUTs = [
    'Andaman and Nicobar Islands',
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chandigarh',
    'Chhattisgarh',
    'Dadra and Nagar Haveli and Daman and Diu',
    'Delhi',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jammu and Kashmir',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Ladakh',
    'Lakshadweep',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Puducherry',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
  ];

  final List<String> _socialLinks = [];

  late final String _initialName;
  late final String _initialBio;
  late final String _initialLocation;
  late final String _initialStory;
  late final String _initialState;
  late final List<String> _initialSocialLinks;
  late final List<String> _initialPortfolioUrls;
  late final List<String> _initialExhibitionPictureUrls;

  bool _isChangesSaved = false;

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    final p = widget.existingProfile;
    _initialName = p?.name ?? widget.user.name;
    _initialBio = p?.bio ?? '';
    _initialLocation = p?.location ?? '';
    _initialStory = p?.story ?? '';
    _initialState = p?.state ?? '';
    _initialSocialLinks = List.from(p?.socialLinks ?? []);
    _initialPortfolioUrls = List.from(p?.portfolio ?? []);
    _initialExhibitionPictureUrls = List.from(p?.exhibitionPictures ?? []);

    _nameController.text = _initialName;
    _bioController.text = _initialBio;
    _locationController.text = _initialLocation;
    _storyController.text = _initialStory;

    _nameController.addListener(_onFieldChanged);
    _bioController.addListener(_onFieldChanged);
    _locationController.addListener(_onFieldChanged);
    _storyController.addListener(_onFieldChanged);
    _socialController.addListener(_onFieldChanged);

    if (p != null) {
      if (p.state.isNotEmpty && _indianStatesAndUTs.contains(p.state)) {
        _selectedState = p.state;
      }
      _socialLinks.addAll(_initialSocialLinks);
      _existingPortfolioUrls.addAll(_initialPortfolioUrls);
      _existingExhibitionPictureUrls.addAll(_initialExhibitionPictureUrls);
    } else {
      _restoreDraft();
    }
  }

  Future<void> _restoreDraft() async {
    final draft = await CreatorOnboardingDraftStore.load(widget.user.uid);
    if (draft == null || !mounted) return;
    setState(() {
      _nameController.text = draft.name;
      _bioController.text = draft.bio;
      _locationController.text = draft.location;
      _storyController.text = draft.story;
      _socialController.text = draft.pendingSocialLink;
      _selectedState = _indianStatesAndUTs.contains(draft.state)
          ? draft.state
          : null;
      _socialLinks
        ..clear()
        ..addAll(draft.socialLinks);
      _profileImage = draft.profileImagePath == null
          ? null
          : File(draft.profileImagePath!);
      _portfolioImages
        ..clear()
        ..addAll(draft.portfolioImagePaths.map(File.new));
      _exhibitionImages
        ..clear()
        ..addAll(draft.exhibitionImagePaths.map(File.new));
    });
  }

  Future<void> _saveDraft() => CreatorOnboardingDraftStore.save(
    widget.user.uid,
    CreatorOnboardingDraft(
      name: _nameController.text,
      bio: _bioController.text,
      location: _locationController.text,
      story: _storyController.text,
      state: _selectedState ?? '',
      pendingSocialLink: _socialController.text,
      socialLinks: List.of(_socialLinks),
      profileImagePath: _profileImage?.path,
      portfolioImagePaths: _portfolioImages.map((image) => image.path).toList(),
      exhibitionImagePaths: _exhibitionImages
          .map((image) => image.path)
          .toList(),
    ),
  );

  bool get _hasUnsavedChanges {
    if (_profileImage != null) return true;
    if (_portfolioImages.isNotEmpty) return true;
    if (_exhibitionImages.isNotEmpty) return true;

    if (_nameController.text.trim() != _initialName.trim()) return true;
    if (_bioController.text.trim() != _initialBio.trim()) return true;
    if (_locationController.text.trim() != _initialLocation.trim()) return true;
    if (_storyController.text.trim() != _initialStory.trim()) return true;
    if (_socialController.text.trim().isNotEmpty) return true;
    if ((_selectedState ?? '') != _initialState) return true;

    if (!listEquals(_socialLinks, _initialSocialLinks)) return true;
    if (!listEquals(_existingPortfolioUrls, _initialPortfolioUrls)) return true;
    if (!listEquals(
      _existingExhibitionPictureUrls,
      _initialExhibitionPictureUrls,
    )) {
      return true;
    }

    return false;
  }

  Future<bool?> _showDiscardChangesDialog() {
    return showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFFFAF6EE),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Discard changes?',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF8B261D),
            fontSize: 20,
          ),
        ),
        content: const Text(
          'You haven\'t saved your changes',
          style: TextStyle(color: Color(0xFF2A1810), fontSize: 14),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF8B261D)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Color(0xFF8B261D),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialogCtx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF8B261D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Discard',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _switchBackToBuyer() async {
    final confirmed = await confirmAccountSwitch(
      context,
      targetSide: 'buyer',
      confirmColor: const Color(0xFF8B261D),
      displayName: widget.user.name,
      email: widget.user.email,
    );
    if (!confirmed || !mounted) return;
    try {
      await _saveDraft();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your creator profile draft.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Changes saved'),
          duration: Duration(seconds: 2),
        ),
      );
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    context.read<AuthBloc>().add(
      AuthSignUpWithRoleRequested(
        uid: widget.user.uid,
        email: widget.user.email,
        name: widget.user.name,
        phone: widget.user.phone,
        role: 'buyer',
      ),
    );
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    _bioController.removeListener(_onFieldChanged);
    _locationController.removeListener(_onFieldChanged);
    _storyController.removeListener(_onFieldChanged);
    _socialController.removeListener(_onFieldChanged);

    _nameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _socialController.dispose();
    _storyController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: kImageQuality,
      maxWidth: kProfileImageMaxSide,
      maxHeight: kProfileImageMaxSide,
    );
    if (pickedFile != null && mounted) {
      final croppedFile = await showDialog<File>(
        context: context,
        builder: (_) => CreatorImageCropDialog(
          imageFile: File(pickedFile.path),
          aspectRatio: 1.0,
          isCircle: true,
          title: 'Crop Profile Picture',
        ),
      );
      if (croppedFile != null) {
        setState(() => _profileImage = croppedFile);
      }
    }
  }

  int get _totalPortfolioImages =>
      _existingPortfolioUrls.length + _portfolioImages.length;

  /// Picks and crops a banner. With [replace] the current banner is swapped
  /// only once a new one has been chosen, so backing out keeps the old one.
  Future<void> _pickPortfolioImage({bool replace = false}) async {
    if (!replace && _totalPortfolioImages >= 1) return;
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: kImageQuality,
      maxWidth: kProfileImageMaxSide,
      maxHeight: kProfileImageMaxSide,
    );
    if (pickedFile != null && mounted) {
      final croppedFile = await showDialog<File>(
        context: context,
        builder: (_) => CreatorImageCropDialog(
          imageFile: File(pickedFile.path),
          aspectRatio: 16 / 9,
          title: 'Crop Banner Image',
        ),
      );
      if (croppedFile != null) {
        setState(() {
          _existingPortfolioUrls.clear();
          _portfolioImages
            ..clear()
            ..add(croppedFile);
        });
      }
    }
  }

  void _removeBanner() {
    setState(() {
      _existingPortfolioUrls.clear();
      _portfolioImages.clear();
    });
  }

  Future<void> _pickExhibitionImage() async {
    final remaining = _maxExhibitionPictures - _totalExhibitionPictures;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 10 exhibition pictures allowed.'),
        ),
      );
      return;
    }
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: kImageQuality,
      maxWidth: kProfileImageMaxSide,
      maxHeight: kProfileImageMaxSide,
    );
    if (pickedFile != null && mounted) {
      final croppedFile = await showDialog<File>(
        context: context,
        builder: (_) => CreatorImageCropDialog(
          imageFile: File(pickedFile.path),
          aspectRatio: 1.0,
          title: 'Crop Exhibition Picture',
        ),
      );
      if (croppedFile != null) {
        setState(() => _exhibitionImages.add(croppedFile));
      }
    }
  }

  static final RegExp _domainPattern = RegExp(
    r'^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?)+$',
  );

  /// True only for something that is actually a link (a real domain, with or
  /// without a scheme/path) — not arbitrary free text.
  bool _isValidLink(String raw) {
    if (raw.contains(' ')) return false;
    final candidate = raw.contains('://') ? raw : 'https://$raw';
    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.host.isEmpty) return false;
    return _domainPattern.hasMatch(uri.host);
  }

  void _addSocialLink() {
    final raw = _socialController.text.trim();
    if (raw.isEmpty) return;
    if (!_isValidLink(raw)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid link, e.g. instagram.com/yourshop'),
        ),
      );
      return;
    }
    final normalized = raw.contains('://') ? raw : 'https://$raw';
    if (_socialLinks.contains(normalized)) {
      _socialController.clear();
      return;
    }
    setState(() {
      _socialLinks.add(normalized);
      _socialController.clear();
    });
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState!.validate()) {
      context.read<CreatorBloc>().add(
        CreatorSubmitOnboarding(
          uid: widget.user.uid,
          name: _nameController.text.trim(),
          profileImageFile: _profileImage,
          bio: _bioController.text.trim(),
          location: _locationController.text.trim(),
          state: _selectedState ?? '',
          socialLinks: List.of(_socialLinks),
          portfolioImageFiles: List.of(_portfolioImages),
          exhibitionImageFiles: List.of(_exhibitionImages),
          story: _storyController.text.trim(),
          existingProfileImageUrl: widget.existingProfile?.profileImage,
          existingPortfolioUrls: List.of(_existingPortfolioUrls),
          existingExhibitionPictureUrls: List.of(
            _existingExhibitionPictureUrls,
          ),
        ),
      );
    }
  }

  ImageProvider? _getProfileImageProvider() {
    if (_profileImage != null) {
      if (kIsWeb) {
        return NetworkImage(_profileImage!.path);
      } else {
        return FileImage(_profileImage!);
      }
    }
    if (widget.existingProfile != null &&
        widget.existingProfile!.profileImage.isNotEmpty) {
      return NetworkImage(widget.existingProfile!.profileImage);
    }
    return null;
  }

  Widget _buildFileImageWidget(
    File file, {
    required double width,
    required double height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (kIsWeb) {
      return Image.network(
        file.path,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: Colors.grey),
      );
    } else {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, color: Colors.grey),
      );
    }
  }

  void _showImagePreviewDialog({
    String? imageUrl,
    File? imageFile,
    required String title,
  }) {
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.black.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.65,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stack) => const Icon(
                              Icons.broken_image,
                              color: Colors.white,
                              size: 64,
                            ),
                          )
                        : imageFile != null
                        ? _buildFileImageWidget(
                            imageFile,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.contain,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.existingProfile != null;

    return PopScope(
      canPop: !_hasUnsavedChanges || _isChangesSaved,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final shouldDiscard = await _showDiscardChangesDialog();
        if (shouldDiscard == true && mounted) {
          navigator.pop();
        }
      },
      child: BuyerBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text(
              isEditMode ? 'Edit Creator Profile' : 'Creator Onboarding',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF8B261D),
              ),
            ),
            iconTheme: const IconThemeData(color: Color(0xFF8B261D)),
            actions: [
              BlocBuilder<CreatorBloc, CreatorState>(
                buildWhen: (previous, current) =>
                    previous.isRunning(CreatorAction.saveProfile) !=
                    current.isRunning(CreatorAction.saveProfile),
                builder: (context, state) {
                  final saving = state.isRunning(CreatorAction.saveProfile);
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Center(
                      child: FilledButton(
                        onPressed: saving ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF8B261D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        child: saving
                            ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isEditMode ? 'Save' : 'Launch',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
              if (!isEditMode && widget.user.hasBuyerRole)
                IconButton(
                  tooltip: 'Switch back to buyer',
                  onPressed: _switchBackToBuyer,
                  icon: const Icon(
                    Icons.swap_horiz_rounded,
                    color: Color(0xFF8B261D),
                  ),
                ),
              if (!isEditMode)
                IconButton(
                  onPressed: () =>
                      context.read<AuthBloc>().add(AuthLogoutRequested()),
                  icon: const Icon(Icons.logout, color: Color(0xFF8B261D)),
                ),
            ],
          ),
          body: BlocConsumer<CreatorBloc, CreatorState>(
            listenWhen: (previous, current) =>
                previous.actionId != current.actionId &&
                current.action == CreatorAction.saveProfile &&
                current.actionStatus != CreatorActionStatus.inProgress,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.of(context);
              if (state.actionStatus == CreatorActionStatus.failure) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      state.actionMessage ?? 'Could not save your profile.',
                    ),
                  ),
                );
                return;
              }
              _isChangesSaved = true;
              if (!isEditMode) {
                CreatorOnboardingDraftStore.clear(widget.user.uid);
                CreatorProfileCompletionStore.save(
                  widget.user.uid,
                  isCompleted: true,
                );
              }
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    isEditMode ? 'Profile updated.' : 'Welcome to MadeByHands!',
                  ),
                ),
              );
              if (isEditMode) Navigator.pop(context);
            },
            buildWhen: (previous, current) =>
                previous.isRunning(CreatorAction.saveProfile) !=
                current.isRunning(CreatorAction.saveProfile),
            builder: (context, state) {
              final saving = state.isRunning(CreatorAction.saveProfile);
              return AbsorbPointer(
                absorbing: saving,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24.0,
                    16.0,
                    24.0,
                    MediaQuery.of(context).viewInsets.bottom + 24.0,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _OnboardingHeader(isEditMode: isEditMode),
                        const SizedBox(height: 30),
                        _buildProfileImagePicker(),
                        const SizedBox(height: 30),
                        _buildFormFields(),
                        const SizedBox(height: 30),
                        _buildExhibitionPicturesSection(),
                        const SizedBox(height: 30),
                        _buildSocialLinksSection(),
                        const SizedBox(height: 30),
                        _buildPortfolioSection(),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    final hasImage =
        _profileImage != null ||
        (widget.existingProfile != null &&
            widget.existingProfile!.profileImage.isNotEmpty);

    return Column(
      children: [
        const Center(
          child: Text(
            'Profile Picture',
            style: TextStyle(color: Color(0xFF8A8F82), fontSize: 12),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Stack(
            children: [
              GestureDetector(
                onTap: hasImage
                    ? () {
                        if (_profileImage != null) {
                          _showImagePreviewDialog(
                            imageFile: _profileImage,
                            title: 'Profile Picture',
                          );
                        } else if (widget.existingProfile != null &&
                            widget.existingProfile!.profileImage.isNotEmpty) {
                          _showImagePreviewDialog(
                            imageUrl: widget.existingProfile!.profileImage,
                            title: 'Profile Picture',
                          );
                        }
                      }
                    : _pickProfileImage,
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: const Color(
                    0xFF8B261D,
                  ).withValues(alpha: 0.1),
                  backgroundImage: _getProfileImageProvider(),
                  child: !hasImage
                      ? const Icon(
                          Icons.person,
                          size: 60,
                          color: Color(0xFF8B261D),
                        )
                      : null,
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF8B261D),
                  radius: 20,
                  child: IconButton(
                    onPressed: _pickProfileImage,
                    icon: const Icon(
                      Icons.camera_alt,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Artisan/Studio Name *',
            prefixIcon: Icon(Icons.storefront),
          ),
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _locationController,
          decoration: const InputDecoration(
            labelText: 'Complete Address *',
            hintText: 'House/Street, Locality, City, PIN Code',
            prefixIcon: Icon(Icons.location_on_outlined),
            alignLabelWithHint: true,
          ),
          maxLines: 3,
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          initialValue: _selectedState,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'State / Union Territory *',
            prefixIcon: Icon(Icons.map_outlined),
          ),
          hint: const Text('Select State or Union Territory'),
          items: _indianStatesAndUTs.map((state) {
            return DropdownMenuItem<String>(value: state, child: Text(state));
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedState = value;
            });
          },
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _bioController,
          decoration: const InputDecoration(
            labelText: 'Short Bio *',
            alignLabelWithHint: true,
          ),
          maxLines: 3,
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: _storyController,
          decoration: const InputDecoration(
            labelText: 'Your Creator Story *',
            hintText: 'Tell us your inspiration...',
            alignLabelWithHint: true,
          ),
          maxLines: 5,
          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
        ),
      ],
    );
  }

  Widget _buildExhibitionPicturesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Exhibition Pictures',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF8B261D),
                ),
              ),
            ),
            Text(
              '$_totalExhibitionPictures/$_maxExhibitionPictures',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8A8F82),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Showcase photos of your studio, past exhibitions, or craft displays (max 10).',
          style: TextStyle(fontSize: 12, color: Color(0xFF8A8F82)),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 120,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              if (_totalExhibitionPictures < _maxExhibitionPictures)
                _buildAddExhibitionButton(),
              ..._existingExhibitionPictureUrls.asMap().entries.map(
                (e) => _buildExistingExhibitionItem(e.key, e.value),
              ),
              ..._exhibitionImages.asMap().entries.map(
                (e) => _buildExhibitionItem(e.key, e.value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddExhibitionButton() {
    return GestureDetector(
      onTap: _pickExhibitionImage,
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6EE),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFF8B261D).withValues(alpha: 0.3),
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: Color(0xFF8A8F82)),
            SizedBox(height: 4),
            Text(
              'Add Photo',
              style: TextStyle(fontSize: 11, color: Color(0xFF8A8F82)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExistingExhibitionItem(int index, String url) {
    return Padding(
      padding: const EdgeInsets.only(left: 12.0),
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => _showImagePreviewDialog(
              imageUrl: url,
              title: 'Exhibition Picture ${index + 1}',
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.network(
                url,
                width: 120,
                height: 120,
                fit: BoxFit.cover,
                cacheWidth: 360,
                errorBuilder: (_, _, _) => Container(
                  width: 120,
                  height: 120,
                  color: const Color(0xFFEAE7DC),
                  child: const Icon(Icons.broken_image, color: Colors.grey),
                ),
              ),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => setState(
                () => _existingExhibitionPictureUrls.removeAt(index),
              ),
              child: const CircleAvatar(
                radius: 12,
                backgroundColor: Colors.red,
                child: Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExhibitionItem(int index, File file) {
    return Padding(
      padding: const EdgeInsets.only(left: 12.0),
      child: Stack(
        children: [
          GestureDetector(
            onTap: () => _showImagePreviewDialog(
              imageFile: file,
              title: 'Exhibition Picture ${index + 1}',
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: _buildFileImageWidget(file, width: 120, height: 120),
            ),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => setState(() => _exhibitionImages.removeAt(index)),
              child: const CircleAvatar(
                radius: 12,
                backgroundColor: Colors.red,
                child: Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialLinksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Social Links',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF8B261D),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _socialController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  hintText: 'e.g. instagram.com/yourshop',
                  prefixIcon: Icon(Icons.link),
                ),
                onFieldSubmitted: (_) => _addSocialLink(),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.filled(
              onPressed: _addSocialLink,
              icon: const Icon(Icons.add, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF8B261D),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: _socialLinks
              .map(
                (link) => Chip(
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      link,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  onDeleted: () => setState(() => _socialLinks.remove(link)),
                  deleteIconColor: Colors.red,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildPortfolioSection() {
    final hasBanner = _totalPortfolioImages > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Banner',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF8B261D),
          ),
        ),
        const SizedBox(height: 10),
        if (!hasBanner)
          GestureDetector(
            onTap: () => _pickPortfolioImage(),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFF8B261D).withValues(alpha: 0.3),
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: Color(0xFF8A8F82)),
                    SizedBox(height: 6),
                    Text(
                      'Add banner',
                      style: TextStyle(fontSize: 12, color: Color(0xFF8A8F82)),
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          // Tapping the banner only previews it; nothing is removed unless the
          // Remove button below is pressed.
          GestureDetector(
            onTap: () => _existingPortfolioUrls.isNotEmpty
                ? _showImagePreviewDialog(
                    imageUrl: _existingPortfolioUrls.first,
                    title: 'Banner Picture',
                  )
                : _showImagePreviewDialog(
                    imageFile: _portfolioImages.first,
                    title: 'Banner Picture',
                  ),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: _existingPortfolioUrls.isNotEmpty
                    ? Image.network(
                        _existingPortfolioUrls.first,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: const Color(0xFFEAE7DC),
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : _buildFileImageWidget(
                        _portfolioImages.first,
                        width: double.infinity,
                        height: double.infinity,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPortfolioImage(replace: true),
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Replace'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF8B261D),
                    side: const BorderSide(color: Color(0xFF8B261D)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _removeBanner,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap the banner to preview it. Use Replace to choose a new one, or Remove to delete it.',
            style: TextStyle(fontSize: 12, color: Color(0xFF8A8F82)),
          ),
        ],
      ],
    );
  }
}

class _OnboardingHeader extends StatelessWidget {
  final bool isEditMode;

  const _OnboardingHeader({this.isEditMode = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEditMode
              ? 'Update Your Studio Profile'
              : 'Complete your Artisan Profile',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF8B261D),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isEditMode
              ? 'Keep your craft story, links, and banner up to date.'
              : 'Tell the world about your craft and story.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF8A8F82)),
        ),
      ],
    );
  }
}
