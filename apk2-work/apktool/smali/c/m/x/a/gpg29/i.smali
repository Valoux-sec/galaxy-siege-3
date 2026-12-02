.class final Lc/m/x/a/gpg29/i;
.super Landroid/os/AsyncTask;


# instance fields
.field final synthetic a:Lc/m/x/a/gpg29/e;


# direct methods
.method constructor <init>(Lc/m/x/a/gpg29/e;)V
    .locals 0

    iput-object p1, p0, Lc/m/x/a/gpg29/i;->a:Lc/m/x/a/gpg29/e;

    invoke-direct {p0}, Landroid/os/AsyncTask;-><init>()V

    return-void
.end method


# virtual methods
.method protected final varargs doInBackground([Ljava/lang/Object;)Ljava/lang/Object;
    .locals 1

    iget-object v0, p0, Lc/m/x/a/gpg29/i;->a:Lc/m/x/a/gpg29/e;

    invoke-virtual {v0}, Lc/m/x/a/gpg29/e;->h()Ljava/lang/String;

    const/4 v0, 0x0

    return-object v0
.end method
