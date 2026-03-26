import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';

class CommentsPreviewWidget extends StatelessWidget {
  final String userId;
  final int maxComments;
  final VoidCallback onViewAllTap;

  const CommentsPreviewWidget({
    Key? key,
    required this.userId,
    this.maxComments = 2, // Show 2 comments by default
    required this.onViewAllTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Access the theme provider
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('userComments')
          .doc(userId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .limit(maxComments)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: SizedBox(
              height: 50,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final comments = snapshot.data?.docs ?? [];

        if (comments.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Row(
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 16,
                  // Apply theme-aware color
                  color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                ),
                const SizedBox(width: 8),
                Text(
                  'No comments yet. Be the first to comment!',
                  style: TextStyle(
                    // Apply theme-aware color
                    color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                'Comments',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  // Apply theme-aware color
                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                ),
              ),
            ),
            ...comments.map((doc) {
              final comment = doc.data() as Map<String, dynamic>;
              final Timestamp? timestamp = comment['createdAt'] as Timestamp?;
              final dateTime = timestamp?.toDate() ?? DateTime.now();
              final formattedDate = DateFormat('MMM d • h:mm a').format(dateTime);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundImage: comment['userProfileImage'] != null &&
                              comment['userProfileImage'].toString().isNotEmpty
                          ? NetworkImage(comment['userProfileImage'])
                              as ImageProvider
                          : const AssetImage(Constant.userPlaceHolder),
                      radius: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                comment['userName'] ?? 'Anonymous',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  // Apply theme-aware color
                                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                formattedDate,
                                style: TextStyle(
                                  // Apply theme-aware color
                                  color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            comment['text'] ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              // Apply theme-aware color
                              color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            // "View All Comments" button
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('userComments')
                  .doc(userId)
                  .collection('comments')
                  .limit(maxComments + 1) // Check if there are more comments than we're showing
                  .snapshots(),
              builder: (context, snapshot) {
                final hasMoreComments = (snapshot.data?.docs.length ?? 0) > maxComments;

                return hasMoreComments
                    ? TextButton(
                        onPressed: onViewAllTap,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                        ),
                        child: Text(
                          'View all comments',
                          style: TextStyle(
                            // Use consistent primary color
                            color: AppThemeData.primary300,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    : const SizedBox();
              },
            ),
          ],
        );
      },
    );
  }
}