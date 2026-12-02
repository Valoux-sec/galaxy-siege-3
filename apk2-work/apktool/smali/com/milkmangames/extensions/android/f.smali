.class final Lcom/milkmangames/extensions/android/f;
.super Ljava/lang/Object;

# interfaces
.implements Lcom/adobe/fre/FREFunction;


# instance fields
.field final synthetic a:Lcom/milkmangames/extensions/android/a;


# direct methods
.method private constructor <init>(Lcom/milkmangames/extensions/android/a;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/f;->a:Lcom/milkmangames/extensions/android/a;

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method

.method synthetic constructor <init>(Lcom/milkmangames/extensions/android/a;B)V
    .locals 0

    invoke-direct {p0, p1}, Lcom/milkmangames/extensions/android/f;-><init>(Lcom/milkmangames/extensions/android/a;)V

    return-void
.end method


# virtual methods
.method public final call(Lcom/adobe/fre/FREContext;[Lcom/adobe/fre/FREObject;)Lcom/adobe/fre/FREObject;
    .locals 1

    iget-object v0, p0, Lcom/milkmangames/extensions/android/f;->a:Lcom/milkmangames/extensions/android/a;

    invoke-virtual {v0}, Lcom/milkmangames/extensions/android/a;->h()V

    const/4 v0, 0x0

    return-object v0
.end method
