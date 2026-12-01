.class Lair/com/myplayyard/gs3/AppEntry$3;
.super Ljava/lang/Object;
.source "AppEntry.java"

# interfaces
.implements Landroid/content/ServiceConnection;


# annotations
.annotation system Ldalvik/annotation/EnclosingMethod;
    value = Lair/com/myplayyard/gs3/AppEntry;->launchAIRService()V
.end annotation

.annotation system Ldalvik/annotation/InnerClass;
    accessFlags = 0x0
    name = null
.end annotation


# instance fields
.field final synthetic this$0:Lair/com/myplayyard/gs3/AppEntry;


# direct methods
.method constructor <init>(Lair/com/myplayyard/gs3/AppEntry;)V
    .locals 0

    .prologue
    .line 293
    iput-object p1, p0, Lair/com/myplayyard/gs3/AppEntry$3;->this$0:Lair/com/myplayyard/gs3/AppEntry;

    invoke-direct {p0}, Ljava/lang/Object;-><init>()V

    return-void
.end method


# virtual methods
.method public onServiceConnected(Landroid/content/ComponentName;Landroid/os/IBinder;)V
    .locals 2
    .param p1, "name"    # Landroid/content/ComponentName;
    .param p2, "service"    # Landroid/os/IBinder;

    .prologue
    .line 299
    iget-object v0, p0, Lair/com/myplayyard/gs3/AppEntry$3;->this$0:Lair/com/myplayyard/gs3/AppEntry;

    invoke-virtual {v0, p0}, Lair/com/myplayyard/gs3/AppEntry;->unbindService(Landroid/content/ServiceConnection;)V

    .line 302
    iget-object v0, p0, Lair/com/myplayyard/gs3/AppEntry$3;->this$0:Lair/com/myplayyard/gs3/AppEntry;

    invoke-static {v0}, Lair/com/myplayyard/gs3/AppEntry;->access$300(Lair/com/myplayyard/gs3/AppEntry;)V

    .line 303
    iget-object v0, p0, Lair/com/myplayyard/gs3/AppEntry$3;->this$0:Lair/com/myplayyard/gs3/AppEntry;

    const/4 v1, 0x0

    invoke-static {v0, v1}, Lair/com/myplayyard/gs3/AppEntry;->access$400(Lair/com/myplayyard/gs3/AppEntry;Z)V

    .line 305
    invoke-static {}, Lair/com/myplayyard/gs3/AppEntry;->access$500()Z

    move-result v0

    if-eqz v0, :cond_0

    .line 307
    iget-object v0, p0, Lair/com/myplayyard/gs3/AppEntry$3;->this$0:Lair/com/myplayyard/gs3/AppEntry;

    invoke-static {v0}, Lair/com/myplayyard/gs3/AppEntry;->access$600(Lair/com/myplayyard/gs3/AppEntry;)V

    .line 314
    :goto_0
    return-void

    .line 312
    :cond_0
    invoke-static {}, Lair/com/myplayyard/gs3/AppEntry;->access$700()V

    goto :goto_0
.end method

.method public onServiceDisconnected(Landroid/content/ComponentName;)V
    .locals 0
    .param p1, "name"    # Landroid/content/ComponentName;

    .prologue
    .line 319
    return-void
.end method
