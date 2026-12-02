package gameObjects
{
   import engine.MButton;
   import engine.MSprite;
   import engine.system.Settings;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.Hangar;
   import gameObjects.scenes.MapScene;
   
   public class MapSelector extends MButton
   {
      
      public static var allPlanets:Array = [];
      
      public var g_len:int;
      
      public var g_stars:int;
      
      public var g_iron:int;
      
      public var g_boss:String;
      
      public var g_enemies:String;
      
      public var g_enemyHPCount:int;
      
      public var lock:MSprite;
      
      public var levelStarsMinDist:Number;
      
      public var levelIronMinDist:Number;
      
      public var levelIrons:int;
      
      public var levelStars:int;
      
      public var maxDistance:Number;
      
      public var containerTaked:Boolean;
      
      public var isCompleted:Boolean;
      
      public function MapSelector()
      {
         super();
         allPlanets.push(this);
      }
      
      public static function onShow() : void
      {
         for each(var _loc1_:MapSelector in allPlanets)
         {
            if(_loc1_.parent)
            {
               _loc1_.init();
            }
         }
      }
      
      public function save() : void
      {
         Settings.write(name + "lsmd",levelStarsMinDist);
         Settings.write(name + "limd",levelIronMinDist);
         Settings.write(name + "li",levelIrons);
         Settings.write(name + "ls",levelStars);
         Settings.write(name + "lmaxd",maxDistance);
         Settings.write(name + "conttaked",containerTaked);
      }
      
      public function load() : void
      {
         levelStarsMinDist = Settings.read(name + "lsmd",0);
         levelIronMinDist = Settings.read(name + "limd",0);
         levelIrons = Settings.read(name + "li",g_iron);
         levelStars = Settings.read(name + "ls",g_stars);
         maxDistance = Settings.read(name + "lmaxd",0);
         containerTaked = Settings.read(name + "conttaked",false);
      }
      
      override public function constructor() : void
      {
         callback = onChoose;
         load();
      }
      
      public function isFlyable() : Boolean
      {
         return isUnlocked() && !isCompleted && name != Hangar.currentPlanet;
      }
      
      public function init() : void
      {
         isCompleted = Settings.read(name,false);
         if(isCompleted)
         {
            animation = 170;
         }
         else if(name != "level10")
         {
            animation = 169;
         }
         lock.visible = !isUnlocked();
      }
      
      public function isUnlocked() : Boolean
      {
         return tag <= GameplayScene.currentLevel;
      }
      
      private function onChoose() : void
      {
         MapScene.instance.describePlanet(this);
      }
   }
}

