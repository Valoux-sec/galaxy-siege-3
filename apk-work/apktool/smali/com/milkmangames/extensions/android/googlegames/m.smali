.class final Lcom/milkmangames/extensions/android/googlegames/m;
.super Lcom/milkmangames/extensions/android/googlegames/w;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/m;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/googlegames/w;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    return-void
.end method


# virtual methods
.method protected final a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 3

    const-string v0, "[MMGGPGEx]"

    const-string v1, "Internal sign in request--"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    :try_start_0
    const-string v0, "[MMGGPGEx]"

    const-string v1, "PLUGIN:"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "[MMGGPGEx]"

    const-string v1, "Full plugin:"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v0, "[MMGGPGEx]"

    iget-object v1, p0, Lcom/milkmangames/extensions/android/googlegames/m;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v1}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/Object;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/m;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v0

    invoke-virtual {v0}, Lc/m/x/a/gpg29/e;->b()V
    :try_end_0
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_0} :catch_0

    :goto_0
    const-string v0, "[MMGGPGEx]"

    const-string v1, "Internal request began"

    invoke-static {v0, v1}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const/4 v0, 0x0

    return-object v0

    :catch_0
    move-exception v0

    const-string v1, "[MMGGPGEx]"

    const-string v2, "FAIL !"

    invoke-static {v1, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v0}, Ljava/lang/Exception;->printStackTrace()V

    goto :goto_0
.end method
