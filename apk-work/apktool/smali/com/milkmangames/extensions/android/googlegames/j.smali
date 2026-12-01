.class final Lcom/milkmangames/extensions/android/googlegames/j;
.super Lcom/milkmangames/extensions/android/googlegames/w;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/j;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/googlegames/w;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    return-void
.end method


# virtual methods
.method protected final a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 4

    const/4 v0, 0x0

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsString()Ljava/lang/String;

    move-result-object v0

    const/4 v1, 0x1

    aget-object v1, p1, v1

    invoke-virtual {v1}, Lcom/adobe/fre/FREObject;->getAsInt()I

    move-result v1

    const/4 v2, 0x2

    aget-object v2, p1, v2

    invoke-virtual {v2}, Lcom/adobe/fre/FREObject;->getAsBool()Z

    move-result v2

    iget-object v3, p0, Lcom/milkmangames/extensions/android/googlegames/j;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Ljava/lang/String;)Z

    move-result v3

    if-eqz v3, :cond_0

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/j;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v0

    invoke-virtual {v0, v1, v2}, Lc/m/x/a/gpg29/e;->c(IZ)V

    :goto_0
    const/4 v0, 0x0

    return-object v0

    :cond_0
    iget-object v3, p0, Lcom/milkmangames/extensions/android/googlegames/j;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v3}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v3

    invoke-virtual {v3, v0, v1, v2}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;IZ)V

    goto :goto_0
.end method
