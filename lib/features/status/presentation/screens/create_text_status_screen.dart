import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_bloc.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_event.dart';
import 'package:chattyapp/features/status/presentation/bloc/status_state.dart';
import 'package:chattyapp/features/status/domain/entities/status_item.dart';
import 'package:chattyapp/features/status/presentation/screens/enhanced_status_preview_screen.dart';
import 'package:uuid/uuid.dart';

class CreateTextStatusScreen extends StatefulWidget {
  const CreateTextStatusScreen({Key? key}) : super(key: key);

  @override
  State<CreateTextStatusScreen> createState() => _CreateTextStatusScreenState();
}

class _CreateTextStatusScreenState extends State<CreateTextStatusScreen> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  String _selectedBackground = '#FF5722';
  String _selectedFont = 'default';

  final List<String> _backgroundColors = [
    '#FF5722',
    '#E91E63',
    '#9C27B0',
    '#673AB7',
    '#3F51B5',
    '#2196F3',
    '#03A9F4',
    '#00BCD4',
    '#009688',
    '#4CAF50',
    '#8BC34A',
    '#CDDC39',
    '#FFEB3B',
    '#FFC107',
    '#FF9800',
    '#FF5722',
  ];

  final List<String> _fonts = [
    'default',
    'serif',
    'monospace',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _createStatus() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text')),
      );
      return;
    }

    context.read<StatusBloc>().add(
          CreateTextStatusRequested(
            text: text,
            backgroundColor: _selectedBackground,
            font: _selectedFont,
          ),
        );
  }

  void _previewStatus() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text to preview')),
      );
      return;
    }

    // Create a temporary status item for preview
    final statusItem = StatusItem(
      id: const Uuid().v4(),
      userId: '', // Will be filled by BLoC when posting
      type: StatusType.text,
      textContent: StatusTextContent(
        text: text,
        backgroundColor: _selectedBackground,
        font: _selectedFont,
      ),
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
      // Handle result from preview screen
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
      backgroundColor: Color(int.parse(_selectedBackground.replaceFirst('#', '0xFF'))),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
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
                onPressed: isCreating ? null : _createStatus,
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
      body: Column(
        children: [
          // Text input area
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: TextField(
                  controller: _textController,
                  focusNode: _focusNode,
                  maxLines: null,
                  maxLength: 700,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    fontFamily: _selectedFont == 'default' ? null : _selectedFont,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Type a status...',
                    hintStyle: TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                    ),
                    border: InputBorder.none,
                    counterStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ),
            ),
          ),

          // Controls
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // Font selector
                Row(
                  children: [
                    const Icon(Icons.font_download, color: Colors.white70),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _fonts.map((font) {
                            final isSelected = font == _selectedFont;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedFont = font;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                  ),
                                ),
                                child: Text(
                                  font.toUpperCase(),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontFamily: font == 'default' ? null : font,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Background color selector
                Row(
                  children: [
                    const Icon(Icons.palette, color: Colors.white70),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _backgroundColors.map((color) {
                            final isSelected = color == _selectedBackground;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedBackground = color;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Color(int.parse(color.replaceFirst('#', '0xFF'))),
                                  shape: BoxShape.circle,
                                  border: isSelected ? Border.all(color: Colors.white, width: 3) : Border.all(color: Colors.white54, width: 1),
                                ),
                                child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
