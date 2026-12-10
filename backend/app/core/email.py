"""Secure SMTP email delivery for Bosla."""

import smtplib
import ssl

from email.message import EmailMessage
from email.utils import formataddr

from app.core.config import settings


class EmailDeliveryError(RuntimeError):
    """Raised when email delivery fails."""


class EmailService:

    def send_email(
        self,
        recipient: str,
        subject: str,
        body: str,
    ) -> None:

        mode = settings.EMAIL_DELIVERY_MODE

        if mode == "disabled":
            raise EmailDeliveryError(
                "Email delivery is disabled."
            )

        if mode != "smtp":
            raise EmailDeliveryError(
                "Unsupported email delivery mode."
            )

        if not settings.SMTP_HOST or not settings.SMTP_FROM_EMAIL:
            raise EmailDeliveryError(
                "SMTP configuration is incomplete."
            )

        if not settings.SMTP_USE_TLS:
            raise EmailDeliveryError(
                "Secure SMTP connection is required."
            )

        if settings.SMTP_TIMEOUT_SECONDS <= 0:
            raise EmailDeliveryError(
                "Invalid SMTP timeout."
            )

        password = (
            settings.SMTP_PASSWORD.get_secret_value()
        )

        if bool(settings.SMTP_USERNAME) != bool(password):
            raise EmailDeliveryError(
                "SMTP credentials are incomplete."
            )

        message = EmailMessage()

        message["From"] = formataddr((
            settings.SMTP_FROM_NAME,
            settings.SMTP_FROM_EMAIL,
        ))

        message["To"] = recipient
        message["Subject"] = subject

        message.set_content(body)

        context = ssl.create_default_context()

        try:

            with smtplib.SMTP(
                host=settings.SMTP_HOST,
                port=settings.SMTP_PORT,
                timeout=settings.SMTP_TIMEOUT_SECONDS,
            ) as server:

                server.ehlo()

                server.starttls(context=context)

                server.ehlo()

                if settings.SMTP_USERNAME:

                    server.login(
                        settings.SMTP_USERNAME,
                        password,
                    )

                refused = server.send_message(message)

                if refused:
                    raise EmailDeliveryError(
                        "Email recipient was refused."
                    )

        except (OSError, smtplib.SMTPException):

            raise EmailDeliveryError(
                "Unable to deliver email."
            ) from None

    def send_verification_email(
        self,
        recipient: str,
        otp: str,
    ) -> None:

        subject = "Verify your Bosla account"

        body = (
            "Welcome to Bosla!\n\n"
            f"Your verification code is: {otp}\n\n"
            "This code expires in 10 minutes.\n"
            "Never share this code with anyone.\n\n"
            "If you did not request this code, "
            "you can ignore this email.\n\n"
            "Bosla - Plan Around Reality."
        )

        self.send_email(
            recipient,
            subject,
            body,
        )

    def send_password_reset_email(
        self,
        recipient: str,
        otp: str,
    ) -> None:

        subject = "Reset your Bosla password"

        body = (
            "You requested a password reset.\n\n"
            f"Your password reset code is: {otp}\n\n"
            "This code expires in 10 minutes.\n"
            "Never share this code with anyone.\n\n"
            "If you did not request a password reset, "
            "you can ignore this email.\n\n"
            "Bosla - Plan Around Reality."
        )

        self.send_email(
            recipient,
            subject,
            body,
        )
