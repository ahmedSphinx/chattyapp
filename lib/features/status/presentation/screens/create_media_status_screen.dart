import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_event.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_state.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/presentation/screens/enhanced_status_preview_screen.dart';
import 'package:uuid/uuid.dart';

class CreateMediaStatusScreen extends StatefulWidget {
  final File? mediaFile;
  final StatusType mediaType;

  const CreateMediaStatusScreen({
    Key? key,
    this.mediaFile,
    required this.mediaType,
  }) : super(key: key);

  @override
  State<CreateMediaStatusScreen> createState() => _CreateMediaStatusScreenState();
}

class _CreateMediaStatusScreenState extends State<CreateMediaStatusScreen> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedFile = widget.mediaFile;
    if (_selectedFile == null) {
      _pickMedia();
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia() async {
    try {
      setState(() => _isLoading = true);

      XFile? pickedFile;

      if (widget.mediaType == StatusType.image) {
        pickedFile = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } else if (widget.mediaType == StatusType.video) {
        pickedFile = await _picker.pickVideo(
          source: ImageSource.gallery,
          maxDuration: const Duration(seconds: 30),
        );
      }

      if (pickedFile != null) {
        setState(() {
          _selectedFile = File(pickedFile!.path);
        });
      } else {
        // User cancelled, go back
        Navigator.of(context).pop();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking media: $e')),
      );
      Navigator.of(context).pop();
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openCamera() async {
    try {
      setState(() => _isLoading = true);

      XFile? pickedFile;

      if (widget.mediaType == StatusType.image) {
        pickedFile = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1920,
          maxHeight: 1920,
          imageQuality: 85,
        );
      } else if (widget.mediaType == StatusType.video) {
        pickedFile = await _picker.pickVideo(
          source: ImageSource.camera,
          maxDuration: const Duration(seconds: 30),
        );
      }

      if (pickedFile != null) {
        setState(() {
          _selectedFile = File(pickedFile!.path);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening camera: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _createStatus() {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a media file')),
      );
      return;
    }

    context.read<StatusBloc>().add(
          CreateMediaStatusRequested(
            mediaFile: _selectedFile!,
            mediaType: widget.mediaType,
            caption: _captionController.text.trim().isEmpty ? null : _captionController.text.trim(),
          ),
        );
  }

  void _previewStatus() {
    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a media file to preview')),
      );
      return;
    }

    // Create a temporary status item for preview
    final statusItem = StatusItem(
      id: const Uuid().v4(),
      userId: '',
      type: widget.mediaType,
      localPath: _selectedFile!.path,
      caption: _captionController.text.trim().isEmpty ? null : _captionController.text.trim(),
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      isMine: true,
      uploadStatus: StatusUploadStatus.pending,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnhancedStatusPreviewScreen(
          statusItems: [statusItem],
        ),
      ),
    ).then((result) {
      if (result != null && result is Map) {
        if (result['posted'] == true) {
          Navigator.pop(context); // Go back after posting
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_selectedFile == null)
            IconButton(
              icon: const Icon(Icons.camera_alt, color: Colors.white),
              onPressed: _openCamera,
            ),
          if (_selectedFile != null)
            IconButton(
              icon: const Icon(Icons.preview, color: Colors.white),
              onPressed: _previewStatus,
              tooltip: 'Preview Status',
            ),
          BlocConsumer<StatusBloc, StatusState>(
            listener: (context, state) {
              if (state is StatusCreated) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Status created successfully!')),
                );
              } else if (state is StatusError) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: ${state.message}')),
                );
              }
            },
            builder: (context, state) {
              final isCreating = state is StatusCreating;
              return TextButton(
                onPressed: isCreating || _selectedFile == null ? null : _createStatus,
                child: isCreating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'POST',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : _selectedFile == null
              ? _buildEmptyState()
              : _buildMediaPreview(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.mediaType == StatusType.image ? Icons.photo_library : Icons.video_library,
            size: 80,
            color: Colors.white54,
          ),
          const SizedBox(height: 16),
          Text(
            widget.mediaType == StatusType.image ? 'Select a photo' : 'Select a video',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _openCamera,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Camera'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _pickMedia,
                icon: const Icon(Icons.photo_library),
                label: const Text('Gallery'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaPreview() {
    return Column(
      children: [
        // Media preview
        Expanded(
          child: Container(
            width: double.infinity,
            child: widget.mediaType == StatusType.image
                ? Image.file(
                    _selectedFile!,
                    fit: BoxFit.contain,
                  )
                : Container(
                    color: Colors.grey[800],
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.play_circle_outline,
                            size: 80,
                            color: Colors.white70,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Video Preview',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),

        // Caption input
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.7),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              TextField(
                controller: _captionController,
                maxLines: 3,
                maxLength: 200,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Add a caption...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                  counterStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    onPressed: _pickMedia,
                    icon: const Icon(Icons.photo_library, color: Colors.white70),
                  ),
                  IconButton(
                    onPressed: _openCamera,
                    icon: const Icon(Icons.camera_alt, color: Colors.white70),
                  ),
                  const Spacer(),
                  Text(
                    widget.mediaType == StatusType.image ? 'Photo' : 'Video',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
