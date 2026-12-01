.class public final Lc/m/x/a/gpg29/e;
.super Lc/m/x/a/gpg29/r;

# interfaces
.implements Lc/m/x/a/gpg29/s;
.implements Lcom/google/android/gms/common/api/GoogleApiClient$ConnectionCallbacks;
.implements Lcom/google/android/gms/common/api/GoogleApiClient$OnConnectionFailedListener;


# static fields
.field private static final k:Ljava/util/HashMap;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/HashMap",
            "<",
            "Ljava/lang/Integer;",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation
.end field


# instance fields
.field protected a:Ljava/lang/String;

.field protected b:Lcom/google/android/gms/common/api/GoogleApiClient;

.field protected c:Z

.field protected d:Z

.field protected e:Z

.field protected f:Z

.field protected g:I

.field protected h:Z

.field private l:Z

.field private m:Ljava/util/Map;
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "Ljava/util/Map",
            "<",
            "Ljava/lang/String;",
            "Lcom/adobe/fre/FREBitmapData;",
            ">;"
        }
    .end annotation
.end field


# direct methods
.method static constructor <clinit>()V
    .locals 3

    new-instance v0, Ljava/util/HashMap;

    invoke-direct {v0}, Ljava/util/HashMap;-><init>()V

    sput-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xbba

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Cannot increment non-incremental achievement."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xbb9

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Unknown achievement Id."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xbbb

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Indicates that the incremental achievement was also unlocked when the call was made to increment the achievement."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xbb8

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "An incremental achievement cannot be unlocked directly, so the call to unlock achievement failed."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x8

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The developer has misconfigured their application in some way."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x2

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The GamesClient is in an inconsistent state and must reconnect to the service to resolve the issue. Further calls to the service using the current connection are unlikely to succeed."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x9

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The specified game ID was not recognized by the server."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x1

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "An unspecified error occurred; no more specific information is available. The device logs may provide additional data."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xe

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Was interrupted while waiting for the result."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b5a

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Constant indicating that real-time room ID provided by the user is not a valid or it is not currently active real-time room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x7

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The game is not licensed to the user. Further calls will return the same code."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1770

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The user is not allowed to create a new multiplayer game at this time. This could occur if the user has too many outstanding invitations already."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1771

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The user attempted to invite another user who was not authorized to see the game. This can occur if a trusted tester invites a user who is not a trusted tester while the game is unpublished. In this case, the invitations will not be sent."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x4

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "A network error occurred while attempting to retrieve fresh data, and no data was available locally."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x5

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "A network error occurred while attempting to modify data, but the data was successfully modified locally and will be updated on the network the next time the device is able to sync."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x6

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "A network error occurred while attempting to perform an operation that requires network access. The operation may be retried later."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x3

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "A network error occurred while attempting to retrieve fresh data, but some locally cached data was available. The data returned may be stale and/or incomplete."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/4 v1, 0x0

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The operation was successful."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b5f

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Trying to start a join/create operation while another is already in flight."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b5b

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Constant indicating that the ID of the participant provided by the user is not currently connected to the client in the real-time room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b58

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Failed to initialize the network connection for a real-time room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b5d

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The room is not currently active. This action cannot be performed on an inactive room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b59

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Failed to send message to the peer participant for a real-time room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x1b5c

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Failed to send message to the peer participant for a real-time room, since the user has not joined the room."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x7d0

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "Some of the batched network operations succeeded."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0x7d1

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "All of the request update operations attempted failed."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    const/16 v1, 0xf

    invoke-static {v1}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    const-string v2, "The operation timed out while awaiting the result."

    invoke-virtual {v0, v1, v2}, Ljava/util/HashMap;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    return-void
.end method

.method public constructor <init>(Landroid/app/Activity;Lc/m/x/a/gpg29/t;)V
    .locals 2

    const/4 v1, 0x0

    invoke-direct {p0, p1, p2}, Lc/m/x/a/gpg29/r;-><init>(Landroid/app/Activity;Lc/m/x/a/gpg29/t;)V

    const/4 v0, 0x0

    iput-object v0, p0, Lc/m/x/a/gpg29/e;->a:Ljava/lang/String;

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->c:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->d:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->e:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->f:Z

    const/4 v0, 0x1

    iput v0, p0, Lc/m/x/a/gpg29/e;->g:I

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->l:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->l:Z

    new-instance v0, Ljava/util/HashMap;

    invoke-direct {v0}, Ljava/util/HashMap;-><init>()V

    iput-object v0, p0, Lc/m/x/a/gpg29/e;->m:Ljava/util/Map;

    invoke-interface {p2, p0}, Lc/m/x/a/gpg29/t;->a(Lc/m/x/a/gpg29/s;)V

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->h:Z

    return-void
.end method

.method static synthetic a(Lc/m/x/a/gpg29/e;Ljava/lang/String;ILorg/json/JSONObject;)V
    .locals 3

    sget-object v0, Lc/m/x/a/gpg29/e;->k:Ljava/util/HashMap;

    invoke-static {p2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v1

    invoke-virtual {v0, v1}, Ljava/util/HashMap;->get(Ljava/lang/Object;)Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Ljava/lang/String;

    if-nez v0, :cond_0

    const-string v0, "Unknown Error"

    :cond_0
    const-string v1, "{\'errorId\':-1000,\'message\':\'parse failed\'}"

    :try_start_0
    const-string v2, "errorId"

    invoke-virtual {p3, v2, p2}, Lorg/json/JSONObject;->put(Ljava/lang/String;I)Lorg/json/JSONObject;

    const-string v2, "message"

    invoke-virtual {p3, v2, v0}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    invoke-virtual {p3}, Lorg/json/JSONObject;->toString()Ljava/lang/String;
    :try_end_0
    .catch Lorg/json/JSONException; {:try_start_0 .. :try_end_0} :catch_0

    move-result-object v0

    :goto_0
    invoke-virtual {p0, p1, v0}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    return-void

    :catch_0
    move-exception v0

    invoke-virtual {v0}, Lorg/json/JSONException;->printStackTrace()V

    move-object v0, v1

    goto :goto_0
.end method


# virtual methods
.method public final a(II)V
    .locals 7

    const/4 v4, 0x1

    const/4 v0, -0x1

    const/4 v3, 0x0

    const-string v1, "[MMGGGPlugin]"

    const-string v2, "AResult->"

    invoke-static {v1, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const/16 v1, 0x2711

    if-ne p2, v1, :cond_2

    move v1, v4

    :goto_0
    const v2, 0x8a6bd92

    if-ne p1, v2, :cond_3

    const-string v2, "ACHIEVEMENTS_VIEW_DISMISSED"

    const-string v5, ""

    invoke-virtual {p0, v2, v5}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    move v2, v1

    :goto_1
    const/16 v1, 0x2329

    if-ne p1, v1, :cond_0

    const-string v1, "[MMGGGPlugin]"

    new-instance v5, Ljava/lang/StringBuilder;

    const-string v6, "Activity result sign in, response="

    invoke-direct {v5, v6}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v5, p2}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v5

    invoke-static {v1, v5}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iput-boolean v3, p0, Lc/m/x/a/gpg29/e;->e:Z

    iput-boolean v3, p0, Lc/m/x/a/gpg29/e;->c:Z

    if-ne p2, v0, :cond_6

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V

    :cond_0
    :goto_2
    if-eqz v2, :cond_1

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "State change during view display: reset connection."

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    if-eqz v0, :cond_1

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->disconnect()V

    iput-boolean v3, p0, Lc/m/x/a/gpg29/e;->f:Z

    iget-boolean v0, p0, Lc/m/x/a/gpg29/e;->l:Z

    if-eqz v0, :cond_7

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "ICS->LASTSTATE"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "SIGNED_OUT"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    :goto_3
    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    iput-boolean v0, p0, Lc/m/x/a/gpg29/e;->l:Z

    :cond_1
    return-void

    :cond_2
    move v1, v3

    goto :goto_0

    :cond_3
    const v2, 0x8a6bd93

    if-ne p1, v2, :cond_4

    const-string v2, "LEADERBOARD_VIEW_DISMISSED"

    const-string v5, ""

    invoke-virtual {p0, v2, v5}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    move v2, v1

    goto :goto_1

    :cond_4
    const v2, 0x8a6bd94

    if-ne p1, v2, :cond_5

    const-string v2, "ALL_LEADERBOARDS_VIEW_DISMISSED"

    const-string v5, ""

    invoke-virtual {p0, v2, v5}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    move v2, v1

    goto :goto_1

    :cond_5
    move v2, v3

    goto :goto_1

    :cond_6
    packed-switch p2, :pswitch_data_0

    const-string v1, "There was a problem with sign in.  Please try again later."

    move p2, v0

    move-object v0, v1

    :goto_4
    iput-boolean v3, p0, Lc/m/x/a/gpg29/e;->l:Z

    iput-boolean v3, p0, Lc/m/x/a/gpg29/e;->f:Z

    const-string v1, "SIGN_IN_FAILED"

    invoke-virtual {p0, v1, v0, p2}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Ljava/lang/String;I)V

    goto :goto_2

    :pswitch_0
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const/4 v0, 0x2

    invoke-static {v0}, Lc/m/x/a/gpg29/d;->a(I)Ljava/lang/String;

    move-result-object v0

    goto :goto_4

    :pswitch_1
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    invoke-static {v4}, Lc/m/x/a/gpg29/d;->a(I)Ljava/lang/String;

    move-result-object v0

    goto :goto_4

    :pswitch_2
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const/4 v0, 0x3

    invoke-static {v0}, Lc/m/x/a/gpg29/d;->a(I)Ljava/lang/String;

    move-result-object v0

    goto :goto_4

    :cond_7
    const-string v0, "[MMGGGPlugin]"

    const-string v1, "ICS->NOSTATE"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    goto :goto_3

    :pswitch_data_0
    .packed-switch 0x2712
        :pswitch_1
        :pswitch_2
        :pswitch_0
    .end packed-switch
.end method

.method public final a(IZ)V
    .locals 7

    const/4 v1, 0x1

    const/4 v2, 0x0

    iget v0, p0, Lc/m/x/a/gpg29/e;->g:I

    invoke-static {}, Lcom/google/android/gms/games/Games$GamesOptions;->builder()Lcom/google/android/gms/games/Games$GamesOptions$Builder;

    move-result-object v3

    if-nez p2, :cond_0

    move v0, v1

    :goto_0
    invoke-virtual {v3, v0}, Lcom/google/android/gms/games/Games$GamesOptions$Builder;->setShowConnectingPopup(Z)Lcom/google/android/gms/games/Games$GamesOptions$Builder;

    move-result-object v0

    invoke-virtual {v0}, Lcom/google/android/gms/games/Games$GamesOptions$Builder;->build()Lcom/google/android/gms/games/Games$GamesOptions;

    move-result-object v3

    const-string v4, "[MMGGGPlugin]"

    new-instance v5, Ljava/lang/StringBuilder;

    const-string v0, "Set gOptions showConnecting="

    invoke-direct {v5, v0}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    if-nez p2, :cond_1

    move v0, v1

    :goto_1
    invoke-virtual {v5, v0}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    invoke-static {v4, v0}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "[MMGGGPlugin]"

    new-instance v4, Ljava/lang/StringBuilder;

    const-string v5, "ACTIVITY: "

    invoke-direct {v4, v5}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    iget-object v5, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    invoke-virtual {v4, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/Object;)Ljava/lang/StringBuilder;

    move-result-object v4

    invoke-virtual {v4}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v4

    invoke-static {v0, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "[MMGGGPlugin]"

    const-string v4, "PRE API:"

    invoke-static {v0, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    :try_start_0
    const-string v0, "[MMGGGPlugin]"

    const-string v4, "Builder instance."

    invoke-static {v0, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    new-instance v0, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    iget-object v4, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    invoke-direct {v0, v4}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;-><init>(Landroid/content/Context;)V

    const-string v4, "[MMGGGPlugin]"

    new-instance v5, Ljava/lang/StringBuilder;

    const-string v6, "Builder is: "

    invoke-direct {v5, v6}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v5, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/Object;)Ljava/lang/StringBuilder;

    move-result-object v5

    invoke-virtual {v5}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v5

    invoke-static {v4, v5}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v0, p0}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->addConnectionCallbacks(Lcom/google/android/gms/common/api/GoogleApiClient$ConnectionCallbacks;)Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    move-result-object v4

    invoke-virtual {v4, p0}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->addOnConnectionFailedListener(Lcom/google/android/gms/common/api/GoogleApiClient$OnConnectionFailedListener;)Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    move-result-object v4

    sget-object v5, Lcom/google/android/gms/games/Games;->API:Lcom/google/android/gms/common/api/Api;

    invoke-virtual {v4, v5, v3}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->addApi(Lcom/google/android/gms/common/api/Api;Lcom/google/android/gms/common/api/Api$ApiOptions$HasOptions;)Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    move-result-object v3

    sget-object v4, Lcom/google/android/gms/games/Games;->SCOPE_GAMES:Lcom/google/android/gms/common/api/Scope;

    invoke-virtual {v3, v4}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->addScope(Lcom/google/android/gms/common/api/Scope;)Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    const-string v3, "[MMGGGPlugin]"

    const-string v4, "Post api"

    invoke-static {v3, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v3, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    invoke-virtual {v3}, Landroid/app/Activity;->getWindow()Landroid/view/Window;

    move-result-object v3

    invoke-virtual {v3}, Landroid/view/Window;->getDecorView()Landroid/view/View;

    move-result-object v3

    invoke-virtual {v0, v3}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->setViewForPopups(Landroid/view/View;)Lcom/google/android/gms/common/api/GoogleApiClient$Builder;

    const-string v3, "[MMGGGPlugin]"

    const-string v4, "Prebuild"

    invoke-static {v3, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient$Builder;->build()Lcom/google/android/gms/common/api/GoogleApiClient;

    move-result-object v0

    iput-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    const-string v0, "[MMGGGPlugin]"

    const-string v3, "did build"

    invoke-static {v0, v3}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I
    :try_end_0
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_0} :catch_0

    :goto_2
    const-string v0, "[MMGGGPlugin]"

    new-instance v3, Ljava/lang/StringBuilder;

    const-string v4, "POST CLIENT: "

    invoke-direct {v3, v4}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    iget-object v4, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v3, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/Object;)Ljava/lang/StringBuilder;

    move-result-object v3

    invoke-virtual {v3}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v3

    invoke-static {v0, v3}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    if-lez p1, :cond_2

    :goto_3
    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->d:Z

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "PRECONNECT"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    :try_start_1
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V
    :try_end_1
    .catch Ljava/lang/Exception; {:try_start_1 .. :try_end_1} :catch_1

    :goto_4
    const-string v0, "[MMGGGPlugin]"

    const-string v1, "POSTCONNECT"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void

    :cond_0
    move v0, v2

    goto/16 :goto_0

    :cond_1
    move v0, v2

    goto/16 :goto_1

    :catch_0
    move-exception v0

    const-string v3, "[MMGGGPlugin]"

    const-string v4, "Exception during construction"

    invoke-static {v3, v4}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v0}, Ljava/lang/Exception;->printStackTrace()V

    goto :goto_2

    :cond_2
    move v1, v2

    goto :goto_3

    :catch_1
    move-exception v0

    const-string v1, "[MMGGGPlugin]"

    new-instance v2, Ljava/lang/StringBuilder;

    const-string v3, "CONNECT EXCEPT! "

    invoke-direct {v2, v3}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v0}, Ljava/lang/Exception;->getLocalizedMessage()Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v2

    invoke-static {v1, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v0}, Ljava/lang/Exception;->printStackTrace()V

    goto :goto_4
.end method

.method public final a(Landroid/content/res/Configuration;)V
    .locals 3

    const-string v0, "[MMGGGPlugin]"

    new-instance v1, Ljava/lang/StringBuilder;

    const-string v2, "CONFIG NOW:"

    invoke-direct {v1, v2}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    iget v2, p1, Landroid/content/res/Configuration;->orientation:I

    invoke-virtual {v1, v2}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public final a(Ljava/lang/String;)V
    .locals 4
    .annotation build Landroid/annotation/TargetApi;
        value = 0x3
    .end annotation

    iput-object p1, p0, Lc/m/x/a/gpg29/e;->a:Ljava/lang/String;

    new-instance v0, Lc/m/x/a/gpg29/i;

    invoke-direct {v0, p0}, Lc/m/x/a/gpg29/i;-><init>(Lc/m/x/a/gpg29/e;)V

    const/4 v1, 0x1

    new-array v1, v1, [Ljava/lang/Object;

    const/4 v2, 0x0

    const/4 v3, 0x0

    aput-object v3, v1, v2

    invoke-virtual {v0, v1}, Landroid/os/AsyncTask;->execute([Ljava/lang/Object;)Landroid/os/AsyncTask;

    return-void
.end method

.method public final a(Ljava/lang/String;I)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1}, Lcom/google/android/gms/games/achievement/Achievements;->unlockImmediate(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/j;

    invoke-direct {v1, p0, p2}, Lc/m/x/a/gpg29/j;-><init>(Lc/m/x/a/gpg29/e;I)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final a(Ljava/lang/String;II)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1, p2}, Lcom/google/android/gms/games/achievement/Achievements;->incrementImmediate(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;I)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/k;

    invoke-direct {v1, p0, p2, p3}, Lc/m/x/a/gpg29/k;-><init>(Lc/m/x/a/gpg29/e;II)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final a(Ljava/lang/String;IIIZI)V
    .locals 8

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    move-object v2, p1

    move v3, p2

    move v4, p3

    move v5, p4

    move v6, p5

    invoke-interface/range {v0 .. v6}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->loadTopScores(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;IIIZ)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v7

    new-instance v0, Lc/m/x/a/gpg29/g;

    move-object v1, p0

    move-object v2, p1

    move v3, p3

    move v4, p4

    move v5, p5

    move v6, p6

    invoke-direct/range {v0 .. v6}, Lc/m/x/a/gpg29/g;-><init>(Lc/m/x/a/gpg29/e;Ljava/lang/String;IIZI)V

    invoke-virtual {v7, v0}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final a(Ljava/lang/String;IZ)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1, p3}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->loadLeaderboardMetadata(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;Z)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/p;

    invoke-direct {v1, p0, p1, p2}, Lc/m/x/a/gpg29/p;-><init>(Lc/m/x/a/gpg29/e;Ljava/lang/String;I)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final a(Ljava/lang/String;JILjava/lang/String;)V
    .locals 8

    sget-object v1, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v2, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    move-object v3, p1

    move-wide v4, p2

    move-object v6, p5

    invoke-interface/range {v1 .. v6}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->submitScoreImmediate(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;JLjava/lang/String;)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/o;

    move-object v2, p0

    move-object v3, p1

    move-wide v4, p2

    move v6, p4

    invoke-direct/range {v1 .. v6}, Lc/m/x/a/gpg29/o;-><init>(Lc/m/x/a/gpg29/e;Ljava/lang/String;JI)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final a()Z
    .locals 1

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    if-nez v0, :cond_0

    const/4 v0, 0x0

    :goto_0
    return v0

    :cond_0
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->isConnected()Z

    move-result v0

    goto :goto_0
.end method

.method public final b()V
    .locals 1

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-eqz v0, :cond_0

    :goto_0
    return-void

    :cond_0
    const/4 v0, 0x1

    iput-boolean v0, p0, Lc/m/x/a/gpg29/e;->e:Z

    const/4 v0, 0x0

    iput-boolean v0, p0, Lc/m/x/a/gpg29/e;->l:Z

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V

    goto :goto_0
.end method

.method public final b(IZ)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p2}, Lcom/google/android/gms/games/achievement/Achievements;->load(Lcom/google/android/gms/common/api/GoogleApiClient;Z)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/n;

    invoke-direct {v1, p0, p1}, Lc/m/x/a/gpg29/n;-><init>(Lc/m/x/a/gpg29/e;I)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final b(Ljava/lang/String;)V
    .locals 3

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->getLeaderboardIntent(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;)Landroid/content/Intent;

    move-result-object v0

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const v2, 0x8a6bd93

    invoke-virtual {v1, v0, v2}, Landroid/app/Activity;->startActivityForResult(Landroid/content/Intent;I)V

    return-void
.end method

.method public final b(Ljava/lang/String;I)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1}, Lcom/google/android/gms/games/achievement/Achievements;->revealImmediate(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/m;

    invoke-direct {v1, p0, p2}, Lc/m/x/a/gpg29/m;-><init>(Lc/m/x/a/gpg29/e;I)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final b(Ljava/lang/String;II)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p1, p2}, Lcom/google/android/gms/games/achievement/Achievements;->setStepsImmediate(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;I)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/l;

    invoke-direct {v1, p0, p2, p3}, Lc/m/x/a/gpg29/l;-><init>(Lc/m/x/a/gpg29/e;II)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final b(Ljava/lang/String;IIIZI)V
    .locals 8

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    move-object v2, p1

    move v3, p2

    move v4, p3

    move v5, p4

    move v6, p5

    invoke-interface/range {v0 .. v6}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->loadPlayerCenteredScores(Lcom/google/android/gms/common/api/GoogleApiClient;Ljava/lang/String;IIIZ)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v7

    new-instance v0, Lc/m/x/a/gpg29/h;

    move-object v1, p0

    move-object v2, p1

    move v3, p3

    move v4, p4

    move v5, p5

    move v6, p6

    invoke-direct/range {v0 .. v6}, Lc/m/x/a/gpg29/h;-><init>(Lc/m/x/a/gpg29/e;Ljava/lang/String;IIZI)V

    invoke-virtual {v7, v0}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final c()V
    .locals 2

    const/4 v1, 0x0

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->e:Z

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-static {v0}, Lcom/google/android/gms/games/Games;->signOut(Lcom/google/android/gms/common/api/GoogleApiClient;)Lcom/google/android/gms/common/api/PendingResult;

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->disconnect()V

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->f:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->l:Z

    const-string v0, "SIGNED_OUT"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method

.method public final c(IZ)V
    .locals 2

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1, p2}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->loadLeaderboardMetadata(Lcom/google/android/gms/common/api/GoogleApiClient;Z)Lcom/google/android/gms/common/api/PendingResult;

    move-result-object v0

    new-instance v1, Lc/m/x/a/gpg29/f;

    invoke-direct {v1, p0, p1}, Lc/m/x/a/gpg29/f;-><init>(Lc/m/x/a/gpg29/e;I)V

    invoke-virtual {v0, v1}, Lcom/google/android/gms/common/api/PendingResult;->setResultCallback(Lcom/google/android/gms/common/api/ResultCallback;)V

    return-void
.end method

.method public final d()Ljava/lang/String;
    .locals 2

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-nez v0, :cond_0

    const-string v0, ""

    :goto_0
    return-object v0

    :cond_0
    sget-object v0, Lcom/google/android/gms/games/Games;->Players:Lcom/google/android/gms/games/Players;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/Players;->getCurrentPlayerId(Lcom/google/android/gms/common/api/GoogleApiClient;)Ljava/lang/String;

    move-result-object v0

    goto :goto_0
.end method

.method public final e()Ljava/lang/String;
    .locals 2

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-nez v0, :cond_0

    const/4 v0, 0x0

    :goto_0
    return-object v0

    :cond_0
    sget-object v0, Lcom/google/android/gms/games/Games;->Players:Lcom/google/android/gms/games/Players;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/Players;->getCurrentPlayer(Lcom/google/android/gms/common/api/GoogleApiClient;)Lcom/google/android/gms/games/Player;

    move-result-object v0

    invoke-interface {v0}, Lcom/google/android/gms/games/Player;->getIconImageUrl()Ljava/lang/String;

    move-result-object v0

    goto :goto_0
.end method

.method public final f()Ljava/lang/String;
    .locals 2

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-nez v0, :cond_0

    const/4 v0, 0x0

    :goto_0
    return-object v0

    :cond_0
    sget-object v0, Lcom/google/android/gms/games/Games;->Players:Lcom/google/android/gms/games/Players;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/Players;->getCurrentPlayer(Lcom/google/android/gms/common/api/GoogleApiClient;)Lcom/google/android/gms/games/Player;

    move-result-object v0

    invoke-interface {v0}, Lcom/google/android/gms/games/Player;->getHiResImageUrl()Ljava/lang/String;

    move-result-object v0

    goto :goto_0
.end method

.method public final g()Ljava/lang/String;
    .locals 2

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-nez v0, :cond_0

    const-string v0, ""

    :goto_0
    return-object v0

    :cond_0
    sget-object v0, Lcom/google/android/gms/games/Games;->Players:Lcom/google/android/gms/games/Players;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/Players;->getCurrentPlayer(Lcom/google/android/gms/common/api/GoogleApiClient;)Lcom/google/android/gms/games/Player;

    move-result-object v0

    invoke-interface {v0}, Lcom/google/android/gms/games/Player;->getDisplayName()Ljava/lang/String;

    move-result-object v0

    goto :goto_0
.end method

.method public final h()Ljava/lang/String;
    .locals 5

    invoke-virtual {p0}, Lc/m/x/a/gpg29/e;->a()Z

    move-result v0

    if-nez v0, :cond_0

    const-string v0, "LOAD_AUTH_TOKEN_FAILED"

    const-string v1, "Not signed in"

    const/16 v2, 0x194

    invoke-virtual {p0, v0, v1, v2}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Ljava/lang/String;I)V

    const/4 v0, 0x0

    :goto_0
    return-object v0

    :cond_0
    const-string v0, ""

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->a:Ljava/lang/String;

    if-nez v1, :cond_1

    const-string v1, "oauth2: https://www.googleapis.com/auth/games"

    :goto_1
    :try_start_0
    const-string v2, "[MMGGGPlugin]"

    const-string v3, "try get token...oo"

    invoke-static {v2, v3}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v2, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    iget-object v3, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-static {v3}, Lcom/google/android/gms/games/Games;->getCurrentAccountName(Lcom/google/android/gms/common/api/GoogleApiClient;)Ljava/lang/String;

    move-result-object v3

    invoke-static {v2, v3, v1}, Lcom/google/android/gms/auth/GoogleAuthUtil;->getToken(Landroid/content/Context;Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    :try_end_0
    .catch Lcom/google/android/gms/auth/UserRecoverableAuthException; {:try_start_0 .. :try_end_0} :catch_0
    .catch Ljava/io/IOException; {:try_start_0 .. :try_end_0} :catch_1
    .catch Lcom/google/android/gms/auth/GoogleAuthException; {:try_start_0 .. :try_end_0} :catch_2

    move-result-object v0

    :goto_2
    const-string v1, "[MMGGGPlugin]"

    new-instance v2, Ljava/lang/StringBuilder;

    const-string v3, "Got token:"

    invoke-direct {v2, v3}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v2

    invoke-static {v1, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    new-instance v1, Lorg/json/JSONObject;

    invoke-direct {v1}, Lorg/json/JSONObject;-><init>()V

    const-string v2, "token"

    invoke-static {v1, v2, v0}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/String;)V

    const-string v2, "LOAD_AUTH_TOKEN_SUCCEEDED"

    invoke-virtual {p0, v2, v1}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Lorg/json/JSONObject;)V

    goto :goto_0

    :cond_1
    iget-object v1, p0, Lc/m/x/a/gpg29/e;->a:Ljava/lang/String;

    const-string v2, ""

    invoke-virtual {v1, v2}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-eqz v1, :cond_2

    const-string v1, "oauth2: https://www.googleapis.com/auth/games"

    goto :goto_1

    :cond_2
    iget-object v1, p0, Lc/m/x/a/gpg29/e;->a:Ljava/lang/String;

    goto :goto_1

    :catch_0
    move-exception v1

    invoke-virtual {v1}, Lcom/google/android/gms/auth/UserRecoverableAuthException;->printStackTrace()V

    goto :goto_2

    :catch_1
    move-exception v1

    const-string v2, "LOAD_AUTH_TOKEN_FAILED"

    const-string v3, "IO Error"

    const/16 v4, 0x7d0

    invoke-virtual {p0, v2, v3, v4}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Ljava/lang/String;I)V

    invoke-virtual {v1}, Ljava/io/IOException;->printStackTrace()V

    goto :goto_2

    :catch_2
    move-exception v1

    const-string v2, "LOAD_AUTH_TOKEN_FAILED"

    invoke-virtual {v1}, Lcom/google/android/gms/auth/GoogleAuthException;->getLocalizedMessage()Ljava/lang/String;

    move-result-object v3

    const/16 v4, 0x7d1

    invoke-virtual {p0, v2, v3, v4}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Ljava/lang/String;I)V

    invoke-virtual {v1}, Lcom/google/android/gms/auth/GoogleAuthException;->printStackTrace()V

    goto :goto_2
.end method

.method public final i()V
    .locals 3

    sget-object v0, Lcom/google/android/gms/games/Games;->Achievements:Lcom/google/android/gms/games/achievement/Achievements;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/achievement/Achievements;->getAchievementsIntent(Lcom/google/android/gms/common/api/GoogleApiClient;)Landroid/content/Intent;

    move-result-object v0

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const v2, 0x8a6bd92

    invoke-virtual {v1, v0, v2}, Landroid/app/Activity;->startActivityForResult(Landroid/content/Intent;I)V

    return-void
.end method

.method public final j()V
    .locals 3

    sget-object v0, Lcom/google/android/gms/games/Games;->Leaderboards:Lcom/google/android/gms/games/leaderboard/Leaderboards;

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-interface {v0, v1}, Lcom/google/android/gms/games/leaderboard/Leaderboards;->getAllLeaderboardsIntent(Lcom/google/android/gms/common/api/GoogleApiClient;)Landroid/content/Intent;

    move-result-object v0

    iget-object v1, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const v2, 0x8a6bd94

    invoke-virtual {v1, v0, v2}, Landroid/app/Activity;->startActivityForResult(Landroid/content/Intent;I)V

    return-void
.end method

.method public final k()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onStarted"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public final l()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onRestarted"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    if-eqz v0, :cond_0

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V

    :cond_0
    return-void
.end method

.method public final m()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onResumed"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public final n()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onPaused"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public final o()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onStopped"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    if-eqz v0, :cond_0

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->isConnected()Z

    move-result v0

    if-eqz v0, :cond_0

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->disconnect()V

    :cond_0
    return-void
.end method

.method public final onConnected(Landroid/os/Bundle;)V
    .locals 3

    const/4 v2, 0x1

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Connected! (sign in)"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iput-boolean v2, p0, Lc/m/x/a/gpg29/e;->f:Z

    iget-boolean v0, p0, Lc/m/x/a/gpg29/e;->l:Z

    if-nez v0, :cond_0

    const-string v0, "SIGN_IN_SUCCEEDED"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    :cond_0
    iput-boolean v2, p0, Lc/m/x/a/gpg29/e;->l:Z

    return-void
.end method

.method public final onConnectionFailed(Lcom/google/android/gms/common/ConnectionResult;)V
    .locals 5

    const/16 v4, 0x2329

    const/4 v1, 0x0

    const-string v0, "[MMGGGPlugin]"

    new-instance v2, Ljava/lang/StringBuilder;

    const-string v3, "Connection failed: "

    invoke-direct {v2, v3}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v2, p1}, Ljava/lang/StringBuilder;->append(Ljava/lang/Object;)Ljava/lang/StringBuilder;

    move-result-object v2

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v2

    invoke-static {v0, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-boolean v0, p0, Lc/m/x/a/gpg29/e;->c:Z

    if-eqz v0, :cond_0

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Already resolving."

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    :goto_0
    return-void

    :cond_0
    iget-boolean v0, p0, Lc/m/x/a/gpg29/e;->e:Z

    if-nez v0, :cond_1

    iget-boolean v0, p0, Lc/m/x/a/gpg29/e;->d:Z

    if-eqz v0, :cond_2

    :cond_1
    const-string v0, "[MMGGGPlugin]"

    const-string v2, "Will resolve"

    invoke-static {v0, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->d:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->e:Z

    invoke-virtual {p1}, Lcom/google/android/gms/common/ConnectionResult;->hasResolution()Z

    move-result v0

    if-eqz v0, :cond_3

    :try_start_0
    iget-object v0, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    const/16 v2, 0x2329

    invoke-virtual {p1, v0, v2}, Lcom/google/android/gms/common/ConnectionResult;->startResolutionForResult(Landroid/app/Activity;I)V
    :try_end_0
    .catch Landroid/content/IntentSender$SendIntentException; {:try_start_0 .. :try_end_0} :catch_0

    const/4 v0, 0x1

    :goto_1
    iput-boolean v0, p0, Lc/m/x/a/gpg29/e;->c:Z

    :cond_2
    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->f:Z

    goto :goto_0

    :catch_0
    move-exception v0

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V

    move v0, v1

    goto :goto_1

    :cond_3
    invoke-virtual {p1}, Lcom/google/android/gms/common/ConnectionResult;->getErrorCode()I

    move-result v0

    iget-object v2, p0, Lc/m/x/a/gpg29/e;->i:Landroid/app/Activity;

    invoke-static {v0, v2, v4}, Lcom/google/android/gms/common/GooglePlayServicesUtil;->getErrorDialog(ILandroid/app/Activity;I)Landroid/app/Dialog;

    move-result-object v0

    if-eqz v0, :cond_4

    invoke-virtual {v0}, Landroid/app/Dialog;->show()V

    :goto_2
    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->l:Z

    iput-boolean v1, p0, Lc/m/x/a/gpg29/e;->f:Z

    move v0, v1

    goto :goto_1

    :cond_4
    const-string v0, "SIGN_IN_FAILED"

    const-string v2, "There was an error with sign in.  Please try again later."

    const/4 v3, -0x1

    invoke-virtual {p0, v0, v2, v3}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Ljava/lang/String;I)V

    goto :goto_2
.end method

.method public final onConnectionSuspended(I)V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Connection suspended; reconnect."

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lc/m/x/a/gpg29/e;->b:Lcom/google/android/gms/common/api/GoogleApiClient;

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/GoogleApiClient;->connect()V

    return-void
.end method

.method public final p()V
    .locals 2

    const-string v0, "[MMGGGPlugin]"

    const-string v1, "Container.onDestroyed"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method
