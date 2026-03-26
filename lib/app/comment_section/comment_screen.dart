import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:developer';

import 'package:poolmate/utils/fire_store_utils.dart';

class FireStoreCommentUtils {
  static FirebaseFirestore fireStore = FirebaseFirestore.instance;
  static const String commentsCollection = 'userComments';

  // Get current user ID
  static String? getCurrentUid() {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  // Add a comment to a user profile
   static Future<bool> addComment({
  required String profileUserId,
  required String commentText,
}) async {
  try {
    final currentUserId = getCurrentUid();
    if (currentUserId == null) {
      log('User not logged in');
      return false;
    }

    // Get current user data (optional if you're not using this directly)
    final currentUserDoc = await fireStore
        .collection('users')
        .doc(currentUserId)
        .get();

    if (!currentUserDoc.exists) {
      log('Current user document does not exist');
      return false;
    }

    // Fetch profile user model
    final userModel = await FireStoreUtils.getUserProfile(profileUserId);
    if (userModel == null) {
      log('User profile not found for ID: $profileUserId');
      return false;
    }

    // Debug print
    print("UserModel fetched: ${userModel.toJson()}");

    // Create comment data
    final commentData = {
      'text': commentText,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': currentUserId,
      'userProfileId': profileUserId,
      'userName': userModel.firstName ?? '',
      'userProfileImage': userModel.profilePic ?? '',
    };

    // Store comment
    await fireStore
        .collection(commentsCollection)
        .doc(profileUserId)
        .collection('comments')
        .add(commentData);

    return true;
  } catch (e) {
    log('Error adding comment: $e');
    return false;
  }
}

  // Get all comments for a user profile
  static Stream<QuerySnapshot> getCommentsStream(String profileUserId) {
    return fireStore
        .collection(commentsCollection)
        .doc(profileUserId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Delete a comment
  static Future<bool> deleteComment({
    required String profileUserId,
    required String commentId,
  }) async {
    try {
      final currentUserId = getCurrentUid();
      if (currentUserId == null) {
        log('User not logged in');
        return false;
      }

      // Get the comment to check if the current user is the owner
      final commentDoc = await fireStore
          .collection(commentsCollection)
          .doc(profileUserId)
          .collection('comments')
          .doc(commentId)
          .get();

      if (!commentDoc.exists) {
        log('Comment does not exist');
        return false;
      }

      final commentData = commentDoc.data();
      if (commentData == null) {
        log('Comment data is null');
        return false;
      }

      // Only allow delete if current user is the comment owner or the profile owner
      if (commentData['userId'] == currentUserId || profileUserId == currentUserId) {
        await fireStore
            .collection(commentsCollection)
            .doc(profileUserId)
            .collection('comments')
            .doc(commentId)
            .delete();
        return true;
      } else {
        log('User not authorized to delete this comment');
        return false;
      }
    } catch (e) {
      log('Error deleting comment: $e');
      return false;
    }
  }

  // Count comments for a user profile
  static Future<int?> getCommentsCount(String profileUserId) async {
    try {
      final querySnapshot = await fireStore
          .collection(commentsCollection)
          .doc(profileUserId)
          .collection('comments')
          .count()
          .get();
      
      return querySnapshot.count;
    } catch (e) {
      log('Error counting comments: $e');
      return 0;
    }
  }}