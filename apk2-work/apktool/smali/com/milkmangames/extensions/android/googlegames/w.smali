.class abstract Lcom/milkmangames/extensions/android/googlegames/w;
.super Ljava/lang/Object;

# interfaces
.implements Lcom/adobe/fre/FREFunction;


# instance fields
.field protected b:Lcom/milkmangames/extensions/android/googlegames/a;

.field protected c:Lc/m/x/a/gpg29/e;

.field final synthetic d:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method public constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 1

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/w;->d:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/w;->b:Lcom/milkmangames/extensions/android/googlegames/a;

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/w;->b:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v0

    iput-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/w;->c:Lc/m/x/a/gpg29/e;

    return-void
.end method


# virtual methods
.method protected abstract a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
.end method

.method public call(Lcom/adobe/fre/FREContext;[Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 4

    const/4 v0, 0x0

    :try_start_0
    invoke-virtual {p0, p2}, Lcom/milkmangames/extensions/android/googlegames/w;->a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    :try_end_0
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_0} :catch_0

    move-result-object v0

    :goto_0
    return-object v0

    :catch_0
    move-exception v1

    const-string v2, "[MMGGPGEx]"

    const-string v3, "Call failed"

    invoke-static {v2, v3}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v2, "[MMGGPGEx]"

    invoke-virtual {v1}, Ljava/lang/Exception;->getMessage()Ljava/lang/String;

    move-result-object v3

    invoke-static {v2, v3}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;)I

    invoke-virtual {v1}, Ljava/lang/Exception;->printStackTrace()V

    goto :goto_0
.end method
