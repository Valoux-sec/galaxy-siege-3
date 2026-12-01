.class public Lc/m/x/a/gpg29/r;
.super Ljava/lang/Object;


# instance fields
.field public i:Landroid/app/Activity;

.field j:Lc/m/x/a/gpg29/t;


# direct methods
.method public constructor <init>(Landroid/app/Activity;Lc/m/x/a/gpg29/t;)V
    .locals 0

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lc/m/x/a/gpg29/r;->i:Landroid/app/Activity;

    iput-object p2, p0, Lc/m/x/a/gpg29/r;->j:Lc/m/x/a/gpg29/t;

    return-void
.end method


# virtual methods
.method public final a(Ljava/lang/String;Ljava/lang/String;)V
    .locals 1

    iget-object v0, p0, Lc/m/x/a/gpg29/r;->j:Lc/m/x/a/gpg29/t;

    invoke-interface {v0, p1, p2}, Lc/m/x/a/gpg29/t;->a(Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method

.method public final a(Ljava/lang/String;Ljava/lang/String;I)V
    .locals 3

    new-instance v1, Lorg/json/JSONObject;

    invoke-direct {v1}, Lorg/json/JSONObject;-><init>()V

    const-string v0, "{\'errorId\':-1000,\'message\':\'parse failed\'}"

    :try_start_0
    const-string v2, "errorId"

    invoke-virtual {v1, v2, p3}, Lorg/json/JSONObject;->put(Ljava/lang/String;I)Lorg/json/JSONObject;

    const-string v2, "message"

    invoke-virtual {v1, v2, p2}, Lorg/json/JSONObject;->put(Ljava/lang/String;Ljava/lang/Object;)Lorg/json/JSONObject;

    invoke-virtual {v1}, Lorg/json/JSONObject;->toString()Ljava/lang/String;
    :try_end_0
    .catch Lorg/json/JSONException; {:try_start_0 .. :try_end_0} :catch_0

    move-result-object v0

    :goto_0
    invoke-virtual {p0, p1, v0}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    return-void

    :catch_0
    move-exception v1

    invoke-virtual {v1}, Lorg/json/JSONException;->printStackTrace()V

    goto :goto_0
.end method

.method public final a(Ljava/lang/String;Lorg/json/JSONObject;)V
    .locals 1

    invoke-virtual {p2}, Lorg/json/JSONObject;->toString()Ljava/lang/String;

    move-result-object v0

    invoke-virtual {p0, p1, v0}, Lc/m/x/a/gpg29/r;->a(Ljava/lang/String;Ljava/lang/String;)V

    return-void
.end method
