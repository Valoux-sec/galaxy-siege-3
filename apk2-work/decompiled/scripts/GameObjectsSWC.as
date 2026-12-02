package
{
   import flash.display.MovieClip;
   import gameObjects.BG_oject;
   import gameObjects.BossHPBar;
   import gameObjects.Bubble;
   import gameObjects.Bullet;
   import gameObjects.Cabin;
   import gameObjects.Coin;
   import gameObjects.Conainer;
   import gameObjects.DragHelp;
   import gameObjects.DronTaker;
   import gameObjects.DronTaker2;
   import gameObjects.Effect;
   import gameObjects.Enemy;
   import gameObjects.EnemyBeam;
   import gameObjects.EnemyShoot;
   import gameObjects.Foreground;
   import gameObjects.Fuel;
   import gameObjects.GalaxyRecord;
   import gameObjects.Generator;
   import gameObjects.Gun;
   import gameObjects.Laser;
   import gameObjects.LevelBar;
   import gameObjects.MagnetTaket;
   import gameObjects.MapSelector;
   import gameObjects.Module;
   import gameObjects.Nuclear;
   import gameObjects.PlasmaGun;
   import gameObjects.PowerUp;
   import gameObjects.Reactor;
   import gameObjects.ResourcesUp;
   import gameObjects.ResultsPanel;
   import gameObjects.Rocket;
   import gameObjects.RocketBig;
   import gameObjects.RocketEnemy;
   import gameObjects.RocketLauncher;
   import gameObjects.Shield;
   import gameObjects.Ship;
   import gameObjects.ShipDuty;
   import gameObjects.ShopItem;
   import gameObjects.Soplo;
   import gameObjects.Taker;
   import gameObjects.Taker2;
   import gameObjects.boss.Boss;
   import gameObjects.boss.BossGun;
   import gameObjects.boss.BossMele;
   import gameObjects.boss.BossRay;
   import gameObjects.boss.Eye;
   import gameObjects.boss.PassiveFlyOut;
   import gameObjects.boss.SubBoss;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.MainMenu;
   import gameObjects.scenes.MapScene;
   import gameObjects.scenes.Shop;
   import gameObjects.scenes.WinRoom;
   
   public class GameObjectsSWC extends MovieClip
   {
      
      private var a:Array = new Array(GameplayScene,MainMenu,WinRoom,LevelBar,Bubble,Star,Generator,TileGridProcessor,Hangar,Module,Ship,Shop,Cabin,Taker,Soplo,Shield,MapScene,Enemy,Bullet,Gun,Taker2,DronTaker,DronTaker2,Laser,Rocket,RocketLauncher,RocketBig,GalaxyRecord,ShopItem,Coin,EnemyBeam,EnemyShoot,Eye,PassiveFlyOut,BossGun,Effect,ShipDuty,BG_oject,Foreground,Boss,BossHPBar,ResultsPanel,MapSelector,Conainer,Fuel,Nuclear,PowerUp,ResourcesUp,BossRay,BossMele,SubBoss,RocketEnemy,DragHelp,PlasmaGun,Reactor,MagnetTaket);
      
      public function GameObjectsSWC()
      {
         super();
      }
   }
}

