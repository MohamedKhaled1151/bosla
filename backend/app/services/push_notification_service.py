"""Firebase Cloud Messaging delivery service."""

import firebase_admin

from firebase_admin import messaging
from firebase_admin import exceptions

from app.core.config import settings

class PushDeliveryError(RuntimeError):
    pass

class InvalidPushTokenError(PushDeliveryError):
    pass

class PushNotificationService:

    def __init__(self):

        self.app = None

    def initialize(self):

        if not settings.PUSH_ENABLED:
            raise PushDeliveryError(
                "Push delivery is disabled."
            )

        if not settings.FCM_PROJECT_ID:
            raise PushDeliveryError(
                "Firebase project is not configured."
            )

        if self.app is None:

            try:

                self.app = firebase_admin.get_app(
                    "bosla-fcm"
                )

            except ValueError:

                self.app = firebase_admin.initialize_app(
                    options={
                        "projectId": settings.FCM_PROJECT_ID,
                        "httpTimeout": 15,
                    },
                    name="bosla-fcm",
                )

    def send(
        self,
        token,
        title,
        body,
        data=None,
        ttl_seconds=300,
    ):

        self.initialize()

        if not token:
            raise InvalidPushTokenError(
                "Push token is missing."
            )

        ttl_seconds = max(1, int(ttl_seconds))

        from datetime import timedelta
        from time import time

        message = messaging.Message(
            token=token,
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data={
                str(key): str(value)
                for key, value in (data or {}).items()
            },
            android=messaging.AndroidConfig(
                ttl=timedelta(seconds=ttl_seconds),
            ),
            apns=messaging.APNSConfig(
                headers={
                    "apns-expiration": str(
                        int(time()) + ttl_seconds
                    )
                },
            ),
            webpush=messaging.WebpushConfig(
                headers={"TTL": str(ttl_seconds)},
            ),
        )

        try:

            return messaging.send(
                message,
                app=self.app,
            )

        except messaging.UnregisteredError:

            raise InvalidPushTokenError(
                "Push token is no longer registered."
            ) from None

        except exceptions.FirebaseError:

            raise PushDeliveryError(
                "Firebase delivery failed."
            ) from None
