const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {setGlobalOptions} = require("firebase-functions");
const {defineString} = require("firebase-functions/params");
const logger = require("firebase-functions/logger");

const admin = require("firebase-admin");
const jwt = require("jsonwebtoken");

admin.initializeApp();

const JWT_SECRET = defineString("JWT_SECRET");

setGlobalOptions({maxInstances: 10});

exports.signGuestPass = onDocumentCreated(
    "passkeys/{passId}",
    async (event) => {
      try {
        const data = event.data.data();

        if (!data.expTime) {
          throw new Error("Missing expTime");
        }

        const expMillis = data.expTime.toMillis();

        const token = jwt.sign(
            {
              passId: event.params.passId,
              lockId: data.lockId,
              exp: Math.floor(expMillis / 1000),
            },
            JWT_SECRET.value(), // ✅ correct
        );

        await event.data.ref.update({token});

        return null;
      } catch (error) {
        logger.error("FULL ERROR:", error);
        throw error;
      }
    },
);
