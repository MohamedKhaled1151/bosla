from unittest.mock import patch
from pydantic import SecretStr

from app.core.config import settings
from app.core.email import (
    EmailService,
    EmailDeliveryError,
)


def run_tests():

    service = EmailService()

    with patch.object(
        settings,
        "EMAIL_DELIVERY_MODE",
        "disabled",
    ):

        try:
            service.send_verification_email(
                "test@example.com",
                "123456",
            )

        except EmailDeliveryError:
            print("[PASS] Disabled email delivery blocked.")

        else:
            raise AssertionError(
                "Disabled delivery was allowed."
            )

    with (
        patch.object(settings, "EMAIL_DELIVERY_MODE", "smtp"),
        patch.object(settings, "SMTP_HOST", "smtp.example.com"),
        patch.object(settings, "SMTP_PORT", 587),
        patch.object(settings, "SMTP_FROM_EMAIL", "bosla@example.com"),
        patch.object(settings, "SMTP_USERNAME", "test-user"),
        patch.object(settings, "SMTP_PASSWORD", SecretStr("test-password")),
        patch.object(settings, "SMTP_USE_TLS", True),
        patch("app.core.email.smtplib.SMTP") as smtp,
    ):

        server = smtp.return_value.__enter__.return_value
        server.send_message.return_value = {}

        service.send_verification_email(
            "test@example.com",
            "123456",
        )

        server.starttls.assert_called_once()

        print("[PASS] Secure SMTP connection verified.")

        server.login.assert_called_once_with(
            "test-user",
            "test-password",
        )

        print("[PASS] SMTP authentication verified.")

        server.send_message.assert_called_once()

        message = server.send_message.call_args.args[0]

        assert message["To"] == "test@example.com"

        print("[PASS] Email recipient verified.")

        assert message["Subject"] == "Verify your Bosla account"

        print("[PASS] Verification email subject verified.")

        assert "123456" in message.get_content()

        print("[PASS] Verification email content verified.")

        server.send_message.reset_mock()

        service.send_password_reset_email(
            "test@example.com",
            "654321",
        )

        message = server.send_message.call_args.args[0]

        assert message["Subject"] == "Reset your Bosla password"
        assert "654321" in message.get_content()

        print("[PASS] Password reset email verified.")

        server.send_message.side_effect = OSError(
            "Simulated SMTP failure"
        )

        try:
            service.send_verification_email(
                "test@example.com",
                "123456",
            )

        except EmailDeliveryError:
            print("[PASS] Email delivery failure handled.")

        else:
            raise AssertionError(
                "SMTP failure was not handled."
            )

    print("[PASS] All 8 email service checks completed.")


if __name__ == "__main__":
    run_tests()
