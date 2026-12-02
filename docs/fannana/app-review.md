# App Review: Fannana Mail on the App Store

What App Store Connect needs for «بريد فنانة» / Fannana Mail
(`net.fannana.mail`). The release steps themselves are `ios-release.md`.

## 2026-12-02: Guideline 2.1, Information Needed (new app submission)

App Review asked for six things, all in the **Notes** field of App Review
Information, then a resubmission: a screen recording, the app's purpose,
setup instructions with credentials, the external services, regional
differences, and authorisation for regulated or third-party material.

### Before resubmitting (owner)

1. **Addresses are released.** An address can only be made in Fannana, and
   Fannana's `email_address` feature still ships hidden (HebasBrush
   `docs/MAIL.md` «Setting it up», card r-311: the daily sending cap comes
   first). While it is hidden, no App Store customer can use this app, and
   App Review reviews apps that are «complete and ready for App Store
   customers».
2. **The source is public.** Twake Mail is AGPL-3.0 (`ios-release.md`
   «Licence»), and the sidebar's «Source code» link opens
   `https://github.com/amkrafie/fannana-mail-source`, a separate repository
   holding a clean snapshot of each released version (no history, no
   personal commit authors). It is created private; the owner switches it
   to public (GitHub → the repository → Settings → General → Danger Zone →
   Change visibility) and pushes the snapshot of the submitted build first.
3. **Push works on the build, or its line goes.** iOS push needs
   `IOS_FCM=supported` and the Firebase setup in `ios-release.md` §3. If a
   new message does not raise a notification on the submitted build, delete
   the push line from the notes: App Review rejects a note that promises
   what the reviewer cannot find.
4. **Filters work with Mailflare.** The filter screen (Settings → Filters)
   appears only when the server offers JMAP filters. Check that a «Reject
   it» rule on a sender stops their mail before naming it in the notes and
   showing it in the recording.
5. **The demo mailbox** exists, holds a few sample messages, and its address
   and password are in App Review Information → Sign-in required.

Checked in the code, no action: the «Increase your space» / upgrade button
from Twake Mail cannot appear in the iPhone app. Its link needs Linagora's
Cozy platform (`premium_cta_provider.dart`, reason `notInsideCozy`), the
sidebar watches it on the web only, and the storage screen and quota banner
draw no button without it. So the app shows no price or purchase.

### The screen recording

On an iPhone running the latest iOS, with the build being submitted:

1. From the home screen, open the app.
2. Sign in with the demo address and password.
3. The inbox: open a message, reply, write a new message with an
   attachment, search.
4. Mark a message as spam.
5. Block a sender: Settings → Filters → new rule → From: an address →
   Reject it.
6. Open the side menu and show «Source code» after the version, on its line; Settings →
   Devices; sign out.
7. In the Fannana Business app: where the address is made (Profile →
   «البيانات» → «📧 بريدك في فنانة») and where the account is deleted
   («🔐 بياناتي» → «حذف حسابي وبياناتي»). App Review asks to see
   registration and deletion; for this app both happen in Fannana.

Upload it where App Review can open it without signing in (an unlisted
video or a shared file link) and put the link first in the notes.

### Notes to paste (English, under 4,000 characters)

> **Screen recording:** [link]. Recorded on [iPhone model], iOS [version],
> with this build.
>
> **Purpose and audience.** Fannana (fannana.net) is a booking and business
> tool for independent beauty artists in Saudi Arabia and the Gulf. Artists
> on a paid Fannana plan can create one professional email address,
> name@fannana.net, so they don't have to use a personal address with their
> clients. Fannana Mail is the mail app for these addresses. It lets them
> read, write, search and organise their mail on their phone, with
> notifications for new mail. Any artist can sign up for Fannana at
> fannana.net and get an address.
>
> **Setup and access.**
> - Sign in with the demo address and password in App Review Information.
>   The mailbox contains sample messages.
> - Accounts are not created in this app. An artist creates her address
>   once, inside Fannana: the Fannana Business app or fannana.net, under
>   Profile → Data → «بريدك في فنانة». This app has no registration. Because
>   it doesn't support account creation, it has no account deletion either
>   (guideline 5.1.1(v)). The address and all its mail are deleted when the
>   artist deletes her Fannana account (Fannana Business → Profile → Data →
>   «حذف حسابي وبياناتي»), or when she asks support@fannana.net.
> - The address is part of a paid Fannana plan, bought on fannana.net. This
>   app sells nothing, and shows no prices or purchase links. It is a free
>   companion to a paid web-based email service (guideline 3.1.3(f)).
> - Unwanted mail: open a message → Mark as spam. To block a sender:
>   Settings → Filters → new rule → From: the address → Reject it.
>
> **External services.**
> - Mailflare: Fannana's own mail server (mail.fannana.net). It stores,
>   sends and receives mail and handles sign-in, over the JMAP standard.
> - Fannana (beauty.fannana.net): creates the mailboxes and suspends them
>   when a plan ends.
> - Apple Push Notification service, through Firebase Cloud Messaging:
>   new-mail notifications.
> - No AI services, payment processors, advertising or analytics.
>
> **Regions.** The app works the same in every region where it is offered.
> It is in Arabic and English.
>
> **Regulation and third-party material.** Fannana Mail is not part of a
> regulated industry and handles no payments. It is built on Twake Mail by
> Linagora, open-source software under the AGPL-3.0 licence. Our modified
> source code is published at https://github.com/amkrafie/fannana-mail-source and
> linked from the app's side menu («Source code», next to the version).

Fill in the bracketed parts. Delete the push line if item 3 above fails, and
the filter lines if item 4 fails.
