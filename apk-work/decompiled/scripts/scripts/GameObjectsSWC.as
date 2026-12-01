package
{
   import flash.display.MovieClip;
   import gameObjects.Acceptor;
   import gameObjects.AlieBaseTaker;
   import gameObjects.Alien;
   import gameObjects.AlienBaseRay;
   import gameObjects.AlienBaseUnit;
   import gameObjects.AlienBeamer;
   import gameObjects.AlienEgg;
   import gameObjects.AlienHeart;
   import gameObjects.AlienPart;
   import gameObjects.AlienShootLair;
   import gameObjects.AlienSpy;
   import gameObjects.Background;
   import gameObjects.Bubble;
   import gameObjects.Bullet;
   import gameObjects.ColorPicker;
   import gameObjects.DescriptionFrame;
   import gameObjects.Flash;
   import gameObjects.Generator;
   import gameObjects.Gun;
   import gameObjects.LevelBar;
   import gameObjects.LevelCongrats;
   import gameObjects.LevelSelector;
   import gameObjects.LogoAligner;
   import gameObjects.LookAt;
   import gameObjects.MMovieClipDelayed;
   import gameObjects.MapStar;
   import gameObjects.Module;
   import gameObjects.NuclearExplode;
   import gameObjects.Resource;
   import gameObjects.Resurce2;
   import gameObjects.Rocket;
   import gameObjects.Ship;
   import gameObjects.ShipWave;
   import gameObjects.StaticUnit;
   import gameObjects.Taker2;
   import gameObjects.TakerMagnet;
   import gameObjects.TargetPointer;
   import gameObjects.scenes.CraftRoom;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.MainMenu;
   import gameObjects.scenes.MapScene;
   import gameObjects.scenes.PlanetDetails;
   import gameObjects.scenes.SettingsScene;
   import gameObjects.scenes.WinRoom;
   
   public class GameObjectsSWC extends MovieClip
   {
      
      private var a:Array = new Array(GameplayScene,MainMenu,WinRoom,LevelBar,Bubble,Star,Generator,TileGridProcessor,AlienPart,Gun,ColorPicker,Module,Background,Ship,Hangar,Acceptor,DescriptionFrame,Alien,Bullet,Rocket,MapScene,LevelSelector,MapStar,PlanetDetails,Resource,Resurce2,Taker2,TargetPointer,StaticUnit,AlienHeart,AlienEgg,AlienShootLair,LevelCongrats,AlienBaseUnit,Flash,TakerMagnet,CraftRoom,LookAt,NuclearExplode,ShipWave,SettingsScene,AlienBeamer,AlieBaseTaker,AlienBaseRay,AlienSpy,MMovieClipDelayed,LogoAligner);
      
      public function GameObjectsSWC()
      {
         super();
      }
   }
}

