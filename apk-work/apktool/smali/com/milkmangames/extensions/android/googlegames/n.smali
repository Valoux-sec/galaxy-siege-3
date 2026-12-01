.class final Lcom/milkmangames/extensions/android/googlegames/n;
.super Lcom/milkmangames/extensions/android/googlegames/w;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/n;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/googlegames/w;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    return-void
.end method


# virtual methods
.method protected final a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 1

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/n;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v0

    invoke-virtual {v0}, Lc/m/x/a/gpg29/e;->e()Ljava/lang/String;

    move-result-object v0

    invoke-static {v0}, Lcom/adobe/fre/FREObject;->newObject(Ljava/lang/String;)Lcom/adobe/fre/FREObject;

    move-result-object v0

    return-object v0
.end method
