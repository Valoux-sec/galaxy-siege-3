.class final Lc/m/x/a/gpg29/h;
.super Ljava/lang/Object;

# interfaces
.implements Lcom/google/android/gms/common/api/ResultCallback;


# annotations
.annotation system Ldalvik/annotation/Signature;
    value = {
        "Ljava/lang/Object;",
        "Lcom/google/android/gms/common/api/ResultCallback",
        "<",
        "Lcom/google/android/gms/games/leaderboard/Leaderboards$LoadScoresResult;",
        ">;"
    }
.end annotation


# instance fields
.field final synthetic a:Ljava/lang/String;

.field final synthetic b:I

.field final synthetic c:I

.field final synthetic d:Z

.field final synthetic e:I

.field final synthetic f:Lc/m/x/a/gpg29/e;


# direct methods
.method constructor <init>(Lc/m/x/a/gpg29/e;Ljava/lang/String;IIZI)V
    .locals 0

    iput-object p1, p0, Lc/m/x/a/gpg29/h;->f:Lc/m/x/a/gpg29/e;

    iput-object p2, p0, Lc/m/x/a/gpg29/h;->a:Ljava/lang/String;

    iput p3, p0, Lc/m/x/a/gpg29/h;->b:I

    iput p4, p0, Lc/m/x/a/gpg29/h;->c:I

    iput-boolean p5, p0, Lc/m/x/a/gpg29/h;->d:Z

    iput p6, p0, Lc/m/x/a/gpg29/h;->e:I

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method


# virtual methods
.method public final synthetic onResult(Lcom/google/android/gms/common/api/Result;)V
    .locals 4

    check-cast p1, Lcom/google/android/gms/games/leaderboard/Leaderboards$LoadScoresResult;

    new-instance v1, Lorg/json/JSONObject;

    invoke-direct {v1}, Lorg/json/JSONObject;-><init>()V

    const-string v0, "leaderboardId"

    iget-object v2, p0, Lc/m/x/a/gpg29/h;->a:Ljava/lang/String;

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/String;)V

    const-string v0, "collection"

    iget v2, p0, Lc/m/x/a/gpg29/h;->b:I

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    const-string v0, "maxResults"

    iget v2, p0, Lc/m/x/a/gpg29/h;->c:I

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    const-string v0, "forceReload"

    iget-boolean v2, p0, Lc/m/x/a/gpg29/h;->d:Z

    invoke-static {v2}, Ljava/lang/Boolean;->valueOf(Z)Ljava/lang/Boolean;

    move-result-object v2

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    const-string v0, "requestId"

    iget v2, p0, Lc/m/x/a/gpg29/h;->e:I

    invoke-static {v2}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;

    move-result-object v2

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    invoke-interface {p1}, Lcom/google/android/gms/games/leaderboard/Leaderboards$LoadScoresResult;->getStatus()Lcom/google/android/gms/common/api/Status;

    move-result-object v0

    invoke-virtual {v0}, Lcom/google/android/gms/common/api/Status;->getStatusCode()I

    move-result v0

    if-nez v0, :cond_1

    new-instance v2, Lorg/json/JSONArray;

    invoke-direct {v2}, Lorg/json/JSONArray;-><init>()V

    invoke-interface {p1}, Lcom/google/android/gms/games/leaderboard/Leaderboards$LoadScoresResult;->getScores()Lcom/google/android/gms/games/leaderboard/LeaderboardScoreBuffer;

    move-result-object v0

    invoke-virtual {v0}, Lcom/google/android/gms/games/leaderboard/LeaderboardScoreBuffer;->iterator()Ljava/util/Iterator;

    move-result-object v3

    :goto_0
    invoke-interface {v3}, Ljava/util/Iterator;->hasNext()Z

    move-result v0

    if-eqz v0, :cond_0

    invoke-interface {v3}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Lcom/google/android/gms/games/leaderboard/LeaderboardScore;

    invoke-static {v0}, Lc/m/x/a/gpg29/q;->a(Lcom/google/android/gms/games/leaderboard/LeaderboardScore;)Lorg/json/JSONObject;

    move-result-object v0

    invoke-virtual {v2, v0}, Lorg/json/JSONArray;->put(Ljava/lang/Object;)Lorg/json/JSONArray;

    goto :goto_0

    :cond_0
    const-string v0, "scores"

    invoke-static {v1, v0, v2}, Lc/m/x/a/gpg29/q;->a(Lorg/json/JSONObject;Ljava/lang/String;Ljava/lang/Object;)V

    iget-object v0, p0, Lc/m/x/a/gpg29/h;->f:Lc/m/x/a/gpg29/e;

    const-string v2, "LOAD_SCORES_SUCCEEDED"

    invoke-virtual {v0, v2, v1}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;Lorg/json/JSONObject;)V

    :goto_1
    return-void

    :cond_1
    iget-object v2, p0, Lc/m/x/a/gpg29/h;->f:Lc/m/x/a/gpg29/e;

    const-string v3, "LOAD_SCORES_FAILED"

    invoke-static {v2, v3, v0, v1}, Lc/m/x/a/gpg29/e;->a(Lc/m/x/a/gpg29/e;Ljava/lang/String;ILorg/json/JSONObject;)V

    goto :goto_1
.end method
