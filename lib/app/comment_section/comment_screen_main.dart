import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:provider/provider.dart';

class CommentScreen extends StatefulWidget {
  final String userId; // User profile ID for which comments are being shown

  const CommentScreen({Key? key, required this.userId}) : super(key: key);

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('You need to be logged in to comment')));
        return;
      }
      await FireStoreUtils.addComment(
        profileUserId: widget.userId,
        commentText: _commentController.text.trim(),
      );

      _commentController.clear();

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Comment added successfully')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error adding comment: $e')));
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Scaffold(
      backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
      appBar: AppBar(
        title: Text(
          'Comments',
          style: TextStyle(
            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
            fontFamily: AppThemeData.semiBold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
          onPressed: () => Get.back(),
        ),
        backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('userComments')
                  .doc(widget.userId)
                  .collection('comments')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No comments yet',
                      style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                    ),
                  );
                }

                final comments = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    final comment = comments[index].data() as Map<String, dynamic>;
                    final Timestamp? timestamp = comment['createdAt'] as Timestamp?;
                    final dateTime = timestamp?.toDate() ?? DateTime.now();
                    final formattedDate = DateFormat('MMM d, yyyy • h:mm a').format(dateTime);

                    return CommentTile(
                      userName: comment['userName'] ?? 'Anonymous',
                      userProfileImage: comment['userProfileImage'] ?? '',
                      text: comment['text'] ?? '',
                      timestamp: formattedDate,
                      themeChange: themeChange,
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey50,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                    decoration: InputDecoration(
                      hintText: 'Write a comment...',
                      hintStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: themeChange.getThem() ? AppThemeData.grey900 : Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _isSubmitting ? null : _submitComment,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  color: AppThemeData.primary300,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CommentTile extends StatelessWidget {
  final String userName;
  final String userProfileImage;
  final String text;
  final String timestamp;
  final DarkThemeProvider themeChange;

  const CommentTile({
    Key? key,
    required this.userName,
    required this.userProfileImage,
    required this.text,
    required this.timestamp,
    required this.themeChange,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundImage: userProfileImage.isNotEmpty ? NetworkImage(userProfileImage) as ImageProvider : const AssetImage(Constant.userPlaceHolder),
            radius: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      userName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      timestamp,
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}