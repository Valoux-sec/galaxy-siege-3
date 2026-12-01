.class final Lcom/milkmangames/extensions/android/googlegames/k;
.super Lcom/milkmangames/extensions/android/googlegames/w;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/googlegames/a;


# direct methods
.method constructor <init>(Lcom/milkmangames/extensions/android/googlegames/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/googlegames/k;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/googlegames/w;-><init>(Lcom/milkmangames/extensions/android/googlegames/a;)V

    return-void
.end method


# virtual methods
.method protected final a([Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 7

    const/4 v0, 0x0

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsString()Ljava/lang/String;

    move-result-object v1

    const/4 v0, 0x1

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsInt()I

    move-result v2

    const/4 v0, 0x2

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsInt()I

    move-result v3

    const/4 v0, 0x3

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsInt()I

    move-result v4

    const/4 v0, 0x4

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsBool()Z

    move-result v5

    const/4 v0, 0x5

    aget-object v0, p1, v0

    invoke-virtual {v0}, Lcom/adobe/fre/FREObject;->getAsInt()I

    move-result v6

    iget-object v0, p0, Lcom/milkmangames/extensions/android/googlegames/k;->a:Lcom/milkmangames/extensions/android/googlegames/a;

    invoke-static {v0}, Lcom/milkmangames/extensions/android/googlegames/a;->a(Lcom/milkmangames/extensions/android/googlegames/a;)Lc/m/x/a/gpg29/e;

    move-result-object v0

    invoke-virtual/range {v0 .. v6}, Lc/m/x/a/gpg29/e;->a(Ljava/lang/String;IIIZI)V

    const/4 v0, 0x0

    return-object v0
.end method
