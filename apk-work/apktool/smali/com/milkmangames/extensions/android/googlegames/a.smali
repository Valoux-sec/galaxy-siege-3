.class public final Lcom/milkmangames/extensions/android/googlegames/a;
.super Lcom/adobe/fre/FREContext;


# instance fields
.field private a:Lc/m/x/a/gpg29/e;

.field private b:Lc/m/x/a/gpg29/a;


# direct methods
.method public constructor <init>()V
    .locals 0

    invoke-direct {p0}, Lcom/adobe/fre/FREContext;-><init>()V

    return-void
.end method

.method static synthetic a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;
    .locals 1

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/a;->a:Lc/m/x/a/gpg29/e;

    return-object v0
.end method

.method protected static a(Ljava/lang/String;)Z
    .locals 2

    const/4 v0, 0x1

    if-nez p0, :cond_1

    :cond_0
    :goto_0
    return v0

    :cond_1
    const-string v1, ""

    invoke-virtual {p0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :cond_0

    const/4 v1, 0x0

    invoke-virtual {p0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z

    move-result v1

    if-nez v1, :cond_0

    const/4 v0, 0x0

    goto :goto_0
.end method


# virtual methods
.method public final a(IZ)V
    .locals 3

    const-string v0, "[MMGGPGEx]"

    const-string v1, "Adapt init"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    new-instance v0, Lc/m/x/a/gpg29/a;

    invoke-direct {v0, p0}, Lc/m/x/a/gpg29/a;-><init>(Lcom/adobe/fre/FREContext;)V

    iput-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/a;->b:Lc/m/x/a/gpg29/a;

    const-string v0, "[MMGGPGEx]"

    const-string v1, "Start plugin"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    new-instance v0, Lc/m/x/a/gpg29/e;

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/googlegames/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    iget-object v2, p0, Lcom/milkmangames/extensions/android/googlegames/a;->b:Lc/m/x/a/gpg29/a;

    invoke-direct {v0, v1, v2}, Lc/m/x/a/gpg29/e;-><init>(Landroid/app/Activity;Lc/m/x/a/gpg29/t;)V

    iput-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/a;->a:Lc/m/x/a/gpg29/e;

    const-string v0, "[MMGGPGEx]"

    new-instance v1, Ljava/lang/StringBuilder;

    const-string v2, "init plugin->"

    invoke-direct {v1, v2}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v1, p2}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/a;->a:Lc/m/x/a/gpg29/e;

    invoke-virtual {v0, p1, p2}, Lc/m/x/a/gpg29/e;->a(IZ)V

    const-string v0, "[MMGGPGEx]"

    const-string v1, "go."

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    return-void
.end method

.method public final dispose()V
    .locals 0

    return-void
.end method

.method public final getFunctions()Ljava/util/Map;
    .locals 3
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()",
            "Ljava/util/Map",
            "<",
            "Ljava/lang/String;",
            "Lcom/adobe/fre/FREFunction;",
            ">;"
        }
    .end annotation

    new-instance v0, Ljava/util/HashMap;

    invoke-direct {v0}, Ljava/util/HashMap;-><init>()V

    const-string v1, "ffiInitGPG"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/b;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/b;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSignIn"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/m;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/m;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiIsSignedIn"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/p;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/p;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLoadGamesAuthToken"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/q;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/q;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSignOut"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/r;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/r;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiGetCurrentPlayerId"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/s;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/s;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiGetCurrentPlayerName"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/t;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/t;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiUnlockAchievement"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/u;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/u;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiIncrementAchievement"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/v;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/v;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSetAchievementSteps"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/c;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/c;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiRevealAchievement"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/d;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/d;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiShowAchievements"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/e;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/e;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLoadAchievements"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/f;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/f;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSubmitScore"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/g;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/g;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiShowLeaderboard"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/h;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/h;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiShowAllLeaderboards"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/i;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/i;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLoadLeaderboardMetadata"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/j;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/j;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLoadTopScores"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/k;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/k;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLoadPlayerCenteredScores"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/l;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/l;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiGetCurrentPlayerIconImageUrl"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/n;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/n;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiGetCurrentPlayerHiResImageUrl"

    new-instance v2, Lcom/milkmangames/extensions/android/googlegames/o;

    invoke-direct {v2, p0}, Lcom/milkmangames/extensions/android/googlegames/o;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    return-object v0
.end method
