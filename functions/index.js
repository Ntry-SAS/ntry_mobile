/**
 * Import function triggers from their respective submodules:
 */

const {setGlobalOptions} = require("firebase-functions");
// const { onRequest } = require("firebase-functions/https");
const {onCall} = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");

const admin = require("firebase-admin");
const jwt = require("jsonwebtoken");

admin.initializeApp();

const db = admin.firestore();
const JWT_SECRET = process.env.JWT_SECRET;

setGlobalOptions({maxInstances: 10});

exports.signGuestPass = onCall(async (request) => {
  try {
    const {passId, lockId, expiresAt} = request.data;

    if (!passId || !lockId || !expiresAt) {
      throw new Error("Missing required fields");
    }

    const now = Date.now();

    const payload = {
      passId,
      lockId,
      iat: Math.floor(now / 1000), // convert from ms
      exp: Math.floor(expiresAt / 1000), // convert from ms
    };

    const token = jwt.sign(payload, JWT_SECRET);

    await db.collection("guestPasses").doc(passId).set({
      lockId,
      expiresAt: admin.firestore.Timestamp.fromMillis(expiresAt),
      token,
      status: "active",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    return {success: true};
  } catch (error) {
    logger.error(error);
    throw new Error("Failed to sign guest pass");
  }
});
