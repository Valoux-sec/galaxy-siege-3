.class final Lcom/milkmangames/extensions/android/googlegames/q;
.super Lcom/milkmangames/extensions/android/googlegames/w;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/q;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/googlegames/w;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    return-void
.end method


# virtual methods
.method protected final a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 2

    const/4 v0, 0x0

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsString()Ljava/lang/String;

    move-result-object v0

    iget-object v1, p0, Lcom/milkmangames/extensions/android/googlegames/q;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v1}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v1

    invoke-virtual {v1, v0}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;)V

    const/4 v0, 0x0

    return-object v0
.end method
