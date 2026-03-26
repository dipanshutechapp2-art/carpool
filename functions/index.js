// functions/index.js

// These lines are like 'import' statements in Dart, bringing in Firebase SDKs.
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp(); // This initializes the Firebase Admin SDK to interact with Firestore, etc.

const db = admin.firestore(); // Get a reference to the Firestore database

// IMPORTANT: This line imports the 'onSchedule' helper from the V2 scheduler module.
const { onSchedule } = require("firebase-functions/v2/scheduler");

// Helper to convert day name string to JavaScript's Date.prototype.getDay() index
// (0 = Sunday, 1 = Monday, ..., 6 = Saturday)
const dayNameToWeekdayIndex = {
  'Sunday': 0, 'Monday': 1, 'Tuesday': 2, 'Wednesday': 3,
  'Thursday': 4, 'Friday': 5, 'Saturday': 6
};

/**
 * This is your main Cloud Function. It's named 'scheduleRecurringRides'.
 * It's set to run on a schedule using 'onSchedule()'.
 *
 * IMPORTANT FOR TESTING:
 * - The current schedule is set to 'every 2 minutes' for quick testing.
 * THIS IS VERY FREQUENT! DO NOT USE THIS IN PRODUCTION FOR LONG.
 * FOR PRODUCTION, YOU WILL CHANGE THIS TO A LESS FREQUENT SCHEDULE
 * like '0 4 * * *' (meaning "every day at 4:00 AM UTC")
 * or '0 4 * * 1' (meaning "every Monday at 4:00 AM UTC").
 * - The timeZone should match the timezone relevant to your ride schedules.
 */
exports.scheduleRecurringRides = onSchedule( // <-- THIS IS THE CORRECT V2 SYNTAX!
  {
    schedule: 'every 2 minutes', // <-- !!! CHANGE THIS FOR PRODUCTION !!!
    timeZone: 'Asia/Kolkata', // Set your desired timezone (e.g., 'Asia/Kolkata' for IST)
  },
  async (context) => {
    // --- Optional: For very precise testing, you can uncomment and adjust this line ---
    // This makes the function *think* the current time is a specific point,
    // regardless of when it actually runs. Helpful for debugging date calculations.
    // const testFunctionRunTime = new Date('2025-07-03T20:00:00Z'); // Example: Thursday, July 3, 2025, 8:00 PM UTC
    // const now = testFunctionRunTime;
    // --- End Optional Testing Override ---

    // By default, 'now' will be the actual current time when the function executes.
    const now = new Date();

    console.log(`[${new Date().toISOString()}] Function 'scheduleRecurringRides' started. Simulating now: ${now.toISOString()}`);

    // 1. Get all active recurring ride patterns from your 'published_rides' collection in Firestore.
    //    (Make sure 'published_rides' is the correct collection name in your Firestore).
    const recurringRidesSnapshot = await db.collection('published_rides')
      .where('isRecurringRide', '==', true) // Only look for rides marked as recurring
      .where('publish', '==', true)         // Only look for active/published rides
      .get();

    if (recurringRidesSnapshot.empty) {
      console.log('No active recurring ride patterns found. Exiting.');
      return null; // Exit if no recurring rides to process
    }

    console.log(`Found ${recurringRidesSnapshot.size} active recurring ride patterns.`);

    // Loop through each recurring ride pattern found
    for (const doc of recurringRidesSnapshot.docs) {
      const recurringRidePattern = doc.data(); // Get the data of the recurring ride pattern
      const driverId = recurringRidePattern.createdBy; // Get the ID of the driver who created it
      const recurringDaysTime = recurringRidePattern.recurringDaysTime; // Get the map of days and times

      // Basic validation for the recurringDaysTime map
      if (!recurringDaysTime || typeof recurringDaysTime !== 'object' || Object.keys(recurringDaysTime).length === 0) {
        console.warn(`  [${doc.id}] Skipping: Invalid or empty 'recurringDaysTime' pattern.`);
        continue; // Skip to the next pattern if this one is invalid
      }

      console.log(`\nProcessing pattern for driver: ${driverId} (Firestore Doc ID: ${doc.id})`);

      // Loop through each day (e.g., 'Monday', 'Tuesday') in the recurring pattern
      for (const dayName in recurringDaysTime) {
        const timeString = recurringDaysTime[dayName]; // Get the time string for this day (e.g., 'TimeOfDay(09:00)')
        // Use a Regular Expression to extract hour and minute from the string
        const match = timeString.match(/TimeOfDay\((\d{2}):(\d{2})\)/);

        if (!match) {
          console.warn(`  [${doc.id}] Skipping day '${dayName}': Invalid time format '${timeString}'.`);
          continue; // Skip to the next day if time format is wrong
        }

        const hour = parseInt(match[1]);   // Extracted hour
        const minute = parseInt(match[2]); // Extracted minute
        const targetWeekday = dayNameToWeekdayIndex[dayName]; // Convert day name to number (0-6)

        if (targetWeekday === undefined) {
          console.warn(`  [${doc.id}] Skipping day '${dayName}': Unknown day name.`);
          continue; // Skip if day name is not recognized
        }

        // --- Calculate the exact future date and time for this specific recurring instance ---
        // 1. Get the start of 'today' based on the function's 'now' (or simulated 'testFunctionRunTime')
        const todayNormalized = new Date(now.getFullYear(), now.getMonth(), now.getDate());

        // 2. Calculate how many days from 'today' it is until the 'targetWeekday'
        let daysUntilTargetDay = (targetWeekday - todayNormalized.getDay() + 7) % 7;

        // 3. Create a Date object for the calculated target date, set to the start of that day
        let targetDate = new Date(todayNormalized);
        targetDate.setDate(todayNormalized.getDate() + daysUntilTargetDay);
        // 4. Set the exact hour and minute for this target date
        targetDate.setHours(hour, minute, 0, 0); // (hour, minute, second, millisecond)

        // 5. IMPORTANT: If the calculated 'targetDate' (e.g., Monday 9 AM) has already passed
        //    compared to the current 'now' when the function is running,
        //    then we need to schedule it for the *next* week.
        if (targetDate <= now) {
          targetDate.setDate(targetDate.getDate() + 7); // Add 7 days to move to the next week
          console.log(`  [${doc.id}] Day '${dayName}' for ${timeString} already passed. Scheduling for next week: ${targetDate.toISOString()}`);
        } else {
          console.log(`  [${doc.id}] Scheduling for: ${targetDate.toISOString()}`);
        }

        // 2. Check if a ride already exists for this driver at this exact 'targetDate'
        const existingRideSnapshot = await db.collection('published_rides')
          .where('createdBy', '==', driverId) // Same driver
          .where('departureDateTime', '==', admin.firestore.Timestamp.fromDate(targetDate)) // Same exact date/time
          .limit(1) // We only need to know if at least one exists
          .get();

        if (existingRideSnapshot.empty) {
          // 3. If no existing ride found, create a new one!
          const newRideId = db.collection('published_rides').doc().id; // Generate a new unique ID for the new ride
          const newRideData = {
            ...recurringRidePattern, // Copy all fields from the original recurring pattern
            id: newRideId,           // Set the new unique ID
            departureDateTime: admin.firestore.Timestamp.fromDate(targetDate), // Set the calculated future date
            createdAt: admin.firestore.FieldValue.serverTimestamp(), // Set a new creation timestamp (when the function created it)
            // Reset dynamic fields for a new instance:
            bookedSeat: "0",         // Start with 0 booked seats for a fresh ride instance
            status: 'placed',        // Set default status (e.g., 'placed')
            driverLocation: null,    // Clear live location data for a new ride
            isDriverLocationSharing: false, // Turn off location sharing by default for new ride
            // Add any other fields that should be different for a new instance if needed
          };

          // Clean up any metadata that might have been copied from the client-side document
          delete newRideData._metadata;

          // Save the new ride document to the 'published_rides' collection
          await db.collection('published_rides').doc(newRideId).set(newRideData);
          console.log(`    ✅ Success: New recurring ride created for driver ${driverId} on ${targetDate.toISOString()} (ID: ${newRideId})`);
        } else {
          console.log(`    Skipping: Ride already exists for driver ${driverId} on ${targetDate.toISOString()}.`);
        }
      }
    }
    console.log('Cloud Function finished: Recurring ride scheduling cycle complete.');
    return null; // Indicates successful completion of the function
  }
); // Closing parenthesis for onSchedule