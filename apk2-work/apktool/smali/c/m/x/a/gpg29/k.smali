.class final Lc/m/x/a/gpg29/k;
.super Ljava/lang/Object;

# interfaces
.implements Lcom/google/android/gms/common/api/ResultCallback;


# annotations
.annotation system Ldalvik/annotation/Signature;
    value = {
        "Ljava/lang/Object;",
        "Lcom/google/android/gms/common/api/ResultCallback",
        "<",
        "Lcom/google/android/gms/games/achievement/Achievements$UpdateAchievementResult;",
        ">;"
    }
.end annotation


# instance fields
.field final synthetic a:I

.field final synthetic b:I

.field final synthetic c:Lc/m/x/a/gpg29/e;


# direct methods
.method constructor <init>(Lc/m/x/a/gpg29/e;II)V
    .locals 0

    iput-object p1, p0, Lc/m/x/a/gpg29/k;->c:Lc/m/x/a/gpg29/e;

    iput p2, p0, Lc/m/x/a/gpg29/k;->a:I

    iput p3, p0, Lc/m/x/a/gpg29/k;->b:I

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method


# virtual methods
.method public final synthetic onResult(Lcom/google/android/gms/common/api/Result;)V
    .locals 4

    check-cast p1, Lcom/google/android/gms/games/achievement/Achievements$UpdateAchievementResult;

    new-instance v0, Lorg/json/JSONObject;

    invoke-direct {v0}, Lorg/json/JSONObject;-><init>()V

    const-string v1, "achievementId"

    invoke-interface {p1}, Lcom/google/android/gms/games/achievement/Achievements$UpdateAchievementResult;->getAchievementId()Ljava/lang/String;

    move-result-object v2

    invoke-static {v0, v1, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/String;)V

    const-string v1, "numSteps"

    iget v2, p0, Lc/m/x/a/gpg29/k;->a:I

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    invoke-static {v0, v1, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    const-string v1, "requestId"

    iget v2, p0, Lc/m/x/a/gpg29/k;->b:I

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    invoke-static {v0, v1, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    invoke-interface {p1}, Lcom/google/android/gms/games/achievement/Achievements$UpdateAchievementResult;->getStatus()Lcom/google/android/gms/common/api/Status;

    move-result-object v1

    invoke-virtual {v1}, Lcom/google/android/gms/common/api/Status;->getStatusCode()I

    move-result v1

    if-nez v1, :cond_0

    iget-object v1, p0, Lc/m/x/a/gpg29/k;->c:Lc/m/x/a/gpg29/e;

    const-string v2, "INCREMENT_ACHIEVEMENT_SUCCEEDED"

    invoke-virtual {v1, v2, v0}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Lorg/json/JSONObject;)V

    :goto_0
    return-void

    :cond_0
    iget-object v2, p0, Lc/m/x/a/gpg29/k;->c:Lc/m/x/a/gpg29/e;

    const-string v3, "INCREMENT_ACHIEVEMENT_FAILED"

    invoke-static {v2, v3, v1, v0}, Lc/m/x/a/gpg29/e;->a(Lc/m/x/a/gpg29/e;Ljava/lang/String;ILorg/json/JSONObject;)V

    goto :goto_0
.end method
