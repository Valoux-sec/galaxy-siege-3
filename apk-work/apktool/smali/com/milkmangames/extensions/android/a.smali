.class public final Lcom/milkmangames/extensions/android/a;
.super Lcom/adobe/fre/FREContext;

# interfaces
.implements Landroid/content/DialogInterface$OnClickListener;


# instance fields
.field private a:Ljava/lang/String;

.field private b:Ljava/lang/String;

.field private c:Ljava/lang/String;

.field private d:Ljava/lang/String;

.field private e:Ljava/lang/String;

.field private f:I

.field private g:I

.field private h:I

.field private i:J

.field private j:J

.field private k:I

.field private l:J

.field private m:J

.field private n:J

.field private o:Z

.field private p:Z

.field private q:Z

.field private r:Ljava/lang/String;

.field private s:Z


# direct methods
.method public constructor <init>()V
    .locals 0

    invoke-direct {p0}, Lcom/adobe/fre/FREContext;-><init>()V

    return-void
.end method

.method private j()Landroid/content/SharedPreferences;
    .locals 5

    const/4 v4, 0x0

    const-string v0, "1"

    :try_start_0
    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    invoke-virtual {v1}, Landroid/app/Activity;->getPackageManager()Landroid/content/pm/PackageManager;

    move-result-object v1

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v2

    invoke-virtual {v2}, Landroid/app/Activity;->getPackageName()Ljava/lang/String;

    move-result-object v2

    const/4 v3, 0x0

    invoke-virtual {v1, v2, v3}, Landroid/content/pm/PackageManager;->getPackageInfo(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;

    move-result-object v1

    iget-object v0, v1, Landroid/content/pm/PackageInfo;->versionName:Ljava/lang/String;
    :try_end_0
    .catch Ljava/lang/Exception; {:try_start_0 .. :try_end_0} :catch_0

    :goto_0
    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    new-instance v2, Ljava/lang/StringBuilder;

    const-string v3, "rbmmgex"

    invoke-direct {v2, v3}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    invoke-virtual {v1, v0, v4}, Landroid/app/Activity;->getSharedPreferences(Ljava/lang/String;I)Landroid/content/SharedPreferences;

    move-result-object v0

    return-object v0

    :catch_0
    move-exception v1

    const-string v1, "[RBExtension]"

    const-string v2, "Couldn\'t read version string!"

    invoke-static {v1, v2}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;)I

    goto :goto_0
.end method


# virtual methods
.method protected final a()V
    .locals 1

    const/4 v0, 0x1

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->s:Z

    return-void
.end method

.method protected final a(Ljava/lang/String;)V
    .locals 0

    iput-object p1, p0, Lcom/milkmangames/extensions/android/a;->r:Ljava/lang/String;

    return-void
.end method

.method protected final a(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V
    .locals 3

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v0

    const-string v1, "connectivity"

    invoke-virtual {v0, v1}, Landroid/app/Activity;->getSystemService(Ljava/lang/String;)Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Landroid/net/ConnectivityManager;

    invoke-virtual {v0}, Landroid/net/ConnectivityManager;->getActiveNetworkInfo()Landroid/net/NetworkInfo;

    move-result-object v0

    if-eqz v0, :cond_0

    const/4 v0, 0x1

    :goto_0
    if-nez v0, :cond_1

    const-string v0, "NETWORK_UNAVAILABLE"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lcom/milkmangames/extensions/android/a;->dispatchStatusEventAsync(Ljava/lang/String;Ljava/lang/String;)V

    :goto_1
    return-void

    :cond_0
    const/4 v0, 0x0

    goto :goto_0

    :cond_1
    sget v0, Landroid/os/Build$VERSION;->SDK_INT:I

    const/16 v1, 0xe

    if-lt v0, v1, :cond_2

    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    const/4 v2, 0x4

    invoke-direct {v0, v1, v2}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;I)V

    :goto_2
    invoke-virtual {v0, p2}, Landroid/app/AlertDialog$Builder;->setMessage(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    invoke-virtual {v0, p1}, Landroid/app/AlertDialog$Builder;->setTitle(Ljava/lang/CharSequence;)Landroid/app/AlertDialog$Builder;

    invoke-virtual {v0, p3, p0}, Landroid/app/AlertDialog$Builder;->setPositiveButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    invoke-virtual {v0, p4, p0}, Landroid/app/AlertDialog$Builder;->setNeutralButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    invoke-virtual {v0, p5, p0}, Landroid/app/AlertDialog$Builder;->setNegativeButton(Ljava/lang/CharSequence;Landroid/content/DialogInterface$OnClickListener;)Landroid/app/AlertDialog$Builder;

    invoke-virtual {v0}, Landroid/app/AlertDialog$Builder;->create()Landroid/app/AlertDialog;

    move-result-object v0

    invoke-virtual {v0}, Landroid/app/AlertDialog;->show()V

    const-string v0, "PROMPT_DISPLAYED"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lcom/milkmangames/extensions/android/a;->dispatchStatusEventAsync(Ljava/lang/String;Ljava/lang/String;)V

    goto :goto_1

    :cond_2
    sget v0, Landroid/os/Build$VERSION;->SDK_INT:I

    const/16 v1, 0xb

    if-lt v0, v1, :cond_3

    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    const/4 v2, 0x2

    invoke-direct {v0, v1, v2}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;I)V

    goto :goto_2

    :cond_3
    new-instance v0, Landroid/app/AlertDialog$Builder;

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v1

    invoke-direct {v0, v1}, Landroid/app/AlertDialog$Builder;-><init>(Landroid/content/Context;)V

    goto :goto_2
.end method

.method protected final a(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;IIII)V
    .locals 6

    const/4 v0, 0x1

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    iput-object p1, p0, Lcom/milkmangames/extensions/android/a;->a:Ljava/lang/String;

    iput-object p2, p0, Lcom/milkmangames/extensions/android/a;->b:Ljava/lang/String;

    iput-object p3, p0, Lcom/milkmangames/extensions/android/a;->c:Ljava/lang/String;

    iput-object p4, p0, Lcom/milkmangames/extensions/android/a;->d:Ljava/lang/String;

    iput-object p5, p0, Lcom/milkmangames/extensions/android/a;->e:Ljava/lang/String;

    iput p6, p0, Lcom/milkmangames/extensions/android/a;->f:I

    iput p7, p0, Lcom/milkmangames/extensions/android/a;->g:I

    iput p8, p0, Lcom/milkmangames/extensions/android/a;->h:I

    iput p9, p0, Lcom/milkmangames/extensions/android/a;->k:I

    const/4 v0, 0x0

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->o:Z

    const/4 v0, 0x0

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->s:Z

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v1

    const-string v2, "firstLaunchedAt"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    const-wide/16 v4, 0x0

    cmp-long v2, v2, v4

    if-nez v2, :cond_0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    const-string v2, "firstLaunchedAt"

    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->n:J

    invoke-interface {v1, v2, v4, v5}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    :cond_0
    const-string v2, "numEvents"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    const-string v2, "numLaunches"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->i:J

    const-string v2, "lastNotNowAt"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    const-string v2, "lastRatedAt"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->l:J

    const-string v2, "neverAgain"

    const/4 v3, 0x0

    invoke-interface {v0, v2, v3}, Landroid/content/SharedPreferences;->getBoolean(Ljava/lang/String;Z)Z

    move-result v0

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    invoke-interface {v1}, Landroid/content/SharedPreferences$Editor;->commit()Z

    return-void
.end method

.method protected final a(Z)V
    .locals 0

    iput-boolean p1, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    return-void
.end method

.method protected final b(Z)V
    .locals 9

    const/4 v3, 0x0

    const/4 v8, -0x1

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v4

    iput-wide v4, p0, Lcom/milkmangames/extensions/android/a;->l:J

    const-string v1, "lastRatedAt"

    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->l:J

    invoke-interface {v0, v1, v4, v5}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    const-string v0, "com.adobe.air"

    iget-boolean v1, p0, Lcom/milkmangames/extensions/android/a;->o:Z

    if-nez v1, :cond_0

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v0

    invoke-virtual {v0}, Landroid/app/Activity;->getPackageName()Ljava/lang/String;

    move-result-object v0

    :cond_0
    new-instance v1, Ljava/lang/StringBuilder;

    const-string v2, "market://details?id="

    invoke-direct {v1, v2}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    sget-object v2, Landroid/os/Build;->MODEL:Ljava/lang/String;

    sget-object v4, Landroid/os/Build;->MANUFACTURER:Ljava/lang/String;

    const-string v5, "[RBExtension]"

    new-instance v6, Ljava/lang/StringBuilder;

    const-string v7, "Deduce -device prefix on "

    invoke-direct {v6, v7}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v6, v2}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    const-string v7, " of "

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6, v4}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v6

    invoke-static {v5, v6}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const-string v5, "Kindle"

    invoke-virtual {v2, v5}, Ljava/lang/String;->indexOf(Ljava/lang/String;)I

    move-result v2

    if-ne v2, v8, :cond_1

    const-string v2, "Amazon"

    invoke-virtual {v4, v2}, Ljava/lang/String;->indexOf(Ljava/lang/String;)I

    move-result v2

    if-eq v2, v8, :cond_5

    :cond_1
    const-string v2, "[RBExtension]"

    const-string v4, "Is kindle"

    invoke-static {v2, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    const/4 v2, 0x1

    :goto_0
    if-nez v2, :cond_2

    iget-boolean v2, p0, Lcom/milkmangames/extensions/android/a;->s:Z

    if-eqz v2, :cond_7

    :cond_2
    new-instance v1, Ljava/lang/StringBuilder;

    const-string v2, "amzn://apps/android?p="

    invoke-direct {v1, v2}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v1

    invoke-virtual {v1}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    new-instance v2, Landroid/content/Intent;

    const-string v4, "android.intent.action.VIEW"

    invoke-static {v1}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;

    move-result-object v5

    invoke-direct {v2, v4, v5}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v4

    invoke-virtual {v4}, Landroid/app/Activity;->getPackageManager()Landroid/content/pm/PackageManager;

    move-result-object v4

    invoke-virtual {v4, v2, v3}, Landroid/content/pm/PackageManager;->queryIntentActivities(Landroid/content/Intent;I)Ljava/util/List;

    move-result-object v2

    invoke-interface {v2}, Ljava/util/List;->size()I

    move-result v2

    if-lez v2, :cond_6

    const-string v0, "[RBExtension]"

    const-string v2, "Using amazon custom scheme"

    invoke-static {v0, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    move-object v0, v1

    :goto_1
    iget-object v1, p0, Lcom/milkmangames/extensions/android/a;->r:Ljava/lang/String;

    if-eqz v1, :cond_3

    iget-object v0, p0, Lcom/milkmangames/extensions/android/a;->r:Ljava/lang/String;

    :cond_3
    new-instance v1, Landroid/content/Intent;

    const-string v2, "android.intent.action.VIEW"

    invoke-static {v0}, Landroid/net/Uri;->parse(Ljava/lang/String;)Landroid/net/Uri;

    move-result-object v0

    invoke-direct {v1, v2, v0}, Landroid/content/Intent;-><init>(Ljava/lang/String;Landroid/net/Uri;)V

    const/high16 v0, 0x40080000    # 2.125f

    invoke-virtual {v1, v0}, Landroid/content/Intent;->addFlags(I)Landroid/content/Intent;

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->getActivity()Landroid/app/Activity;

    move-result-object v0

    invoke-virtual {v0, v1}, Landroid/app/Activity;->startActivity(Landroid/content/Intent;)V

    if-eqz p1, :cond_4

    const-string v0, "RATE_SELECTED"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lcom/milkmangames/extensions/android/a;->dispatchStatusEventAsync(Ljava/lang/String;Ljava/lang/String;)V

    :cond_4
    return-void

    :cond_5
    const-string v2, "[RBExtension]"

    const-string v4, "Not kindle"

    invoke-static {v2, v4}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    move v2, v3

    goto :goto_0

    :cond_6
    const-string v1, "[RBExtension]"

    const-string v2, "Amazon custom scheme is not available here."

    invoke-static {v1, v2}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    new-instance v1, Ljava/lang/StringBuilder;

    const-string v2, "http://www.amazon.com/gp/mas/dl/android?p="

    invoke-direct {v1, v2}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v1, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v0

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    goto :goto_1

    :cond_7
    move-object v0, v1

    goto :goto_1
.end method

.method protected final b()Z
    .locals 10

    const/4 v6, 0x0

    const-wide/16 v8, 0x0

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v1

    const-string v2, "firstLaunchedAt"

    invoke-interface {v0, v2, v8, v9}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    cmp-long v2, v2, v8

    if-nez v2, :cond_0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    const-string v2, "firstLaunchedAt"

    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->n:J

    invoke-interface {v1, v2, v4, v5}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    :cond_0
    const-string v2, "numLaunches"

    invoke-interface {v0, v2, v8, v9}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->i:J

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->i:J

    const-wide/16 v4, 0x1

    add-long/2addr v2, v4

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->i:J

    const-string v2, "numLaunches"

    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->i:J

    invoke-interface {v1, v2, v4, v5}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    const-string v2, "neverAgain"

    invoke-interface {v0, v2, v6}, Landroid/content/SharedPreferences;->getBoolean(Ljava/lang/String;Z)Z

    move-result v0

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    invoke-interface {v1}, Landroid/content/SharedPreferences$Editor;->commit()Z

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->c()Z

    move-result v7

    if-eqz v7, :cond_1

    iget-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    if-eqz v0, :cond_1

    iget-object v1, p0, Lcom/milkmangames/extensions/android/a;->a:Ljava/lang/String;

    iget-object v2, p0, Lcom/milkmangames/extensions/android/a;->b:Ljava/lang/String;

    iget-object v3, p0, Lcom/milkmangames/extensions/android/a;->c:Ljava/lang/String;

    iget-object v4, p0, Lcom/milkmangames/extensions/android/a;->d:Ljava/lang/String;

    iget-object v5, p0, Lcom/milkmangames/extensions/android/a;->e:Ljava/lang/String;

    move-object v0, p0

    invoke-virtual/range {v0 .. v5}, Lcom/milkmangames/extensions/android/a;->a(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    :cond_1
    if-eqz v7, :cond_2

    iget-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    if-eqz v0, :cond_2

    const/4 v0, 0x1

    :goto_0
    return v0

    :cond_2
    move v0, v6

    goto :goto_0
.end method

.method protected final c()Z
    .locals 12

    const/4 v2, 0x0

    const/4 v1, 0x1

    iget v0, p0, Lcom/milkmangames/extensions/android/a;->h:I

    mul-int/lit8 v0, v0, 0x18

    mul-int/lit8 v0, v0, 0x3c

    mul-int/lit8 v0, v0, 0x3c

    mul-int/lit16 v0, v0, 0x3e8

    int-to-long v4, v0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v6

    iget-wide v8, p0, Lcom/milkmangames/extensions/android/a;->n:J

    add-long/2addr v4, v8

    cmp-long v0, v6, v4

    if-ltz v0, :cond_1

    move v0, v1

    :goto_0
    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->j:J

    iget v3, p0, Lcom/milkmangames/extensions/android/a;->g:I

    int-to-long v6, v3

    cmp-long v3, v4, v6

    if-ltz v3, :cond_2

    move v3, v1

    :goto_1
    iget-wide v4, p0, Lcom/milkmangames/extensions/android/a;->i:J

    iget v6, p0, Lcom/milkmangames/extensions/android/a;->f:I

    int-to-long v6, v6

    cmp-long v4, v4, v6

    if-ltz v4, :cond_3

    move v4, v1

    :goto_2
    iget-wide v6, p0, Lcom/milkmangames/extensions/android/a;->m:J

    const-wide/16 v8, 0x0

    cmp-long v5, v6, v8

    if-nez v5, :cond_4

    move v5, v1

    :goto_3
    new-instance v6, Ljava/lang/StringBuilder;

    const-string v7, "Condition check: Days:"

    invoke-direct {v6, v7}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v6, v0}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v6

    const-string v7, ",events: "

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6, v3}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v6

    const-string v7, ",cool: "

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6, v5}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v6

    const-string v7, ",launch: "

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6, v4}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v6

    const-string v7, ", never:"

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    move-result-object v6

    iget-boolean v7, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    invoke-virtual {v6, v7}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;

    move-result-object v6

    invoke-virtual {v6}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v6

    iget-boolean v7, p0, Lcom/milkmangames/extensions/android/a;->o:Z

    if-eqz v7, :cond_0

    const-string v7, "[RBExtension]"

    invoke-static {v7, v6}, Landroid/util/Log;->d(Ljava/lang/String;Ljava/lang/String;)I

    :cond_0
    if-eqz v0, :cond_6

    if-eqz v3, :cond_6

    if-eqz v5, :cond_6

    if-eqz v4, :cond_6

    iget-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    if-nez v0, :cond_6

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->d()Z

    move-result v0

    if-nez v0, :cond_6

    :goto_4
    return v1

    :cond_1
    move v0, v2

    goto :goto_0

    :cond_2
    move v3, v2

    goto :goto_1

    :cond_3
    move v4, v2

    goto :goto_2

    :cond_4
    iget v5, p0, Lcom/milkmangames/extensions/android/a;->k:I

    mul-int/lit8 v5, v5, 0x18

    mul-int/lit8 v5, v5, 0x3c

    mul-int/lit8 v5, v5, 0x3c

    mul-int/lit16 v5, v5, 0x3e8

    int-to-long v6, v5

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v8

    iget-wide v10, p0, Lcom/milkmangames/extensions/android/a;->m:J

    sub-long/2addr v8, v10

    cmp-long v5, v8, v6

    if-ltz v5, :cond_5

    move v5, v1

    goto :goto_3

    :cond_5
    move v5, v2

    goto :goto_3

    :cond_6
    move v1, v2

    goto :goto_4
.end method

.method protected final d()Z
    .locals 4

    iget-wide v0, p0, Lcom/milkmangames/extensions/android/a;->l:J

    const-wide/16 v2, 0x0

    cmp-long v0, v0, v2

    if-nez v0, :cond_0

    const/4 v0, 0x0

    :goto_0
    return v0

    :cond_0
    const/4 v0, 0x1

    goto :goto_0
.end method

.method public final dispose()V
    .locals 0

    return-void
.end method

.method protected final e()Z
    .locals 7

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v1

    const-string v2, "numEvents"

    const-wide/16 v4, 0x0

    invoke-interface {v0, v2, v4, v5}, Landroid/content/SharedPreferences;->getLong(Ljava/lang/String;J)J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    const-wide/16 v4, 0x1

    add-long/2addr v2, v4

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    const-string v0, "numEvents"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    invoke-interface {v1, v0, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v1}, Landroid/content/SharedPreferences$Editor;->commit()Z

    invoke-virtual {p0}, Lcom/milkmangames/extensions/android/a;->c()Z

    move-result v6

    if-eqz v6, :cond_0

    iget-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    if-eqz v0, :cond_0

    iget-object v1, p0, Lcom/milkmangames/extensions/android/a;->a:Ljava/lang/String;

    iget-object v2, p0, Lcom/milkmangames/extensions/android/a;->b:Ljava/lang/String;

    iget-object v3, p0, Lcom/milkmangames/extensions/android/a;->c:Ljava/lang/String;

    iget-object v4, p0, Lcom/milkmangames/extensions/android/a;->d:Ljava/lang/String;

    iget-object v5, p0, Lcom/milkmangames/extensions/android/a;->e:Ljava/lang/String;

    move-object v0, p0

    invoke-virtual/range {v0 .. v5}, Lcom/milkmangames/extensions/android/a;->a(Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V

    :cond_0
    if-eqz v6, :cond_1

    iget-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->q:Z

    if-eqz v0, :cond_1

    const/4 v0, 0x1

    :goto_0
    return v0

    :cond_1
    const/4 v0, 0x0

    goto :goto_0
.end method

.method protected final f()V
    .locals 7

    const/4 v6, 0x0

    const-wide/16 v4, 0x0

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    const-string v1, "firstLaunchedAt"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->n:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    iput-wide v4, p0, Lcom/milkmangames/extensions/android/a;->j:J

    const-string v1, "numEvents"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->j:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    iput-wide v4, p0, Lcom/milkmangames/extensions/android/a;->i:J

    const-string v1, "numLaunches"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->i:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    iput-boolean v6, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    const-string v1, "neverAgain"

    invoke-interface {v0, v1, v6}, Landroid/content/SharedPreferences$Editor;->putBoolean(Ljava/lang/String;Z)Landroid/content/SharedPreferences$Editor;

    iput-wide v4, p0, Lcom/milkmangames/extensions/android/a;->m:J

    const-string v1, "lastNotNowAt"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    iput-wide v4, p0, Lcom/milkmangames/extensions/android/a;->l:J

    const-string v1, "lastRatedAt"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->l:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    return-void
.end method

.method protected final g()V
    .locals 1

    const/4 v0, 0x1

    iput-boolean v0, p0, Lcom/milkmangames/extensions/android/a;->o:Z

    return-void
.end method

.method public final getFunctions()Ljava/util/Map;
    .locals 4
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()",
            "Ljava/util/Map",
            "<",
            "Ljava/lang/String;",
            "Lcom/adobe/fre/FREFunction;",
            ">;"
        }
    .end annotation

    const/4 v3, 0x0

    new-instance v0, Ljava/util/HashMap;

    invoke-direct {v0}, Ljava/util/HashMap;-><init>()V

    const-string v1, "ffiInitRateBox"

    new-instance v2, Lcom/milkmangames/extensions/android/e;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/e;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiOnLaunch"

    new-instance v2, Lcom/milkmangames/extensions/android/h;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/h;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiShowPrompt"

    new-instance v2, Lcom/milkmangames/extensions/android/m;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/m;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiUseTestMode"

    new-instance v2, Lcom/milkmangames/extensions/android/o;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/o;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiAreRatingConditionsMet"

    new-instance v2, Lcom/milkmangames/extensions/android/b;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/b;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiIncrementEventCount"

    new-instance v2, Lcom/milkmangames/extensions/android/d;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/d;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiResetConditions"

    new-instance v2, Lcom/milkmangames/extensions/android/j;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/j;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiDidRateCurrentVersion"

    new-instance v2, Lcom/milkmangames/extensions/android/c;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/c;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSetAutoPrompt"

    new-instance v2, Lcom/milkmangames/extensions/android/k;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/k;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiSetCustomAndroidRateURL"

    new-instance v2, Lcom/milkmangames/extensions/android/l;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/l;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiUseAmazonRateURL"

    new-instance v2, Lcom/milkmangames/extensions/android/n;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/n;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiRateNow"

    new-instance v2, Lcom/milkmangames/extensions/android/i;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/i;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiNever"

    new-instance v2, Lcom/milkmangames/extensions/android/g;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/g;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    const-string v1, "ffiLater"

    new-instance v2, Lcom/milkmangames/extensions/android/f;

    invoke-direct {v2, p0, v3}, Lcom/milkmangames/extensions/android/f;-><init>(Lcom/milkmangames/extensions/android/a;B)V

    invoke-interface {v0, v1, v2}, Ljava/util/Map;->put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;

    return-object v0
.end method

.method protected final h()V
    .locals 4

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    const-string v1, "lastNotNowAt"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    return-void
.end method

.method protected final i()V
    .locals 3

    const/4 v2, 0x1

    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    const-string v1, "neverAgain"

    invoke-interface {v0, v1, v2}, Landroid/content/SharedPreferences$Editor;->putBoolean(Ljava/lang/String;Z)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    iput-boolean v2, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    return-void
.end method

.method public final onClick(Landroid/content/DialogInterface;I)V
    .locals 4

    const/4 v2, 0x1

    invoke-interface {p1}, Landroid/content/DialogInterface;->dismiss()V

    packed-switch p2, :pswitch_data_0

    :goto_0
    return-void

    :pswitch_0
    invoke-virtual {p0, v2}, Lcom/milkmangames/extensions/android/a;->b(Z)V

    goto :goto_0

    :pswitch_1
    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    invoke-static {}, Ljava/lang/System;->currentTimeMillis()J

    move-result-wide v2

    iput-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    const-string v1, "lastNotNowAt"

    iget-wide v2, p0, Lcom/milkmangames/extensions/android/a;->m:J

    invoke-interface {v0, v1, v2, v3}, Landroid/content/SharedPreferences$Editor;->putLong(Ljava/lang/String;J)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    const-string v0, "LATER_SELECTED"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lcom/milkmangames/extensions/android/a;->dispatchStatusEventAsync(Ljava/lang/String;Ljava/lang/String;)V

    goto :goto_0

    :pswitch_2
    invoke-direct {p0}, Lcom/milkmangames/extensions/android/a;->j()Landroid/content/SharedPreferences;

    move-result-object v0

    invoke-interface {v0}, Landroid/content/SharedPreferences;->edit()Landroid/content/SharedPreferences$Editor;

    move-result-object v0

    const-string v1, "neverAgain"

    invoke-interface {v0, v1, v2}, Landroid/content/SharedPreferences$Editor;->putBoolean(Ljava/lang/String;Z)Landroid/content/SharedPreferences$Editor;

    invoke-interface {v0}, Landroid/content/SharedPreferences$Editor;->commit()Z

    iput-boolean v2, p0, Lcom/milkmangames/extensions/android/a;->p:Z

    const-string v0, "NEVER_SELECTED"

    const-string v1, ""

    invoke-virtual {p0, v0, v1}, Lcom/milkmangames/extensions/android/a;->dispatchStatusEventAsync(Ljava/lang/String;Ljava/lang/String;)V

    goto :goto_0

    :pswitch_data_0
    .packed-switch -0x3
        :pswitch_1
        :pswitch_2
        :pswitch_0
    .end packed-switch
.end method
