.class final Lc/m/x/a/gpg29/d;
.super Ljava/lang/Object;


# static fields
.field private static final a:[Ljava/lang/String;


# direct methods
.method static constructor <clinit>()V
    .locals 3

    const/4 v0, 0x4

    new-array v0, v0, [Ljava/lang/String;

    const/4 v1, 0x0

    const-string v2, "*Unknown error."

    aput-object v2, v0, v1

    const/4 v1, 0x1

    const-string v2, "*Failed to sign in. Please check your network connection and try again."

    aput-object v2, v0, v1

    const/4 v1, 0x2

    const-string v2, "*The application is incorrectly configured. Check that the package name and signing certificate match the client ID created in Developer Console. Also, if the application is not yet published, check that the account you are trying to sign in with is listed as a tester account. See logs for more information."

    aput-object v2, v0, v1

    const/4 v1, 0x3

    const-string v2, "*License check failed."

    aput-object v2, v0, v1

    sput-object v0, Lc/m/x/a/gpg29/d;->a:[Ljava/lang/String;

    return-void
.end method

.method static a(I)Ljava/lang/String;
    .locals 1

    if-ltz p0, :cond_0

    sget-object v0, Lc/m/x/a/gpg29/d;->a:[Ljava/lang/String;

    array-length v0, v0

    if-ge p0, v0, :cond_0

    :goto_0
    sget-object v0, Lc/m/x/a/gpg29/d;->a:[Ljava/lang/String;

    aget-object v0, v0, p0

    return-object v0

    :cond_0
    const/4 p0, 0x0

    goto :goto_0
.end method
