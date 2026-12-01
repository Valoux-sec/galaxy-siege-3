package gameObjects
{
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.MFillSprite;
   import engine.MSprite;
   import engine.MStage;
   import flash.filters.ColorMatrixFilter;
   import gameObjects.scenes.GameplayScene;
   import gameObjects.scenes.MapScene;
   
   public class Background extends MDisplayObjectContainer
   {
      
      public static var currentTextures:int = -1;
      
      public static var spaceR:Number;
      
      public static var spaceG:Number;
      
      public static var spaceB:Number;
      
      private static var latestSEED:int;
      
      private var bgPlanets:Array = [];
      
      public var l1:MFillSprite;
      
      public var l2:MFillSprite;
      
      public var shadow:MSprite;
      
      public function Background()
      {
         super();
      }
      
      public static function createBGtextures(param1:int = -1) : void
      {
         var _loc2_:ColorMatrixFilter = null;
         var _loc3_:int = 0;
         if(param1 == -1)
         {
            currentTextures = -1;
            param1 = latestSEED;
         }
         else
         {
            latestSEED = param1;
         }
         if(currentTextures != param1)
         {
            currentTextures = param1;
            Random.seed(param1);
            spaceR = (Random.g() % 40 + 20) / 255;
            spaceG = (Random.g() % 24 + 12) / 255;
            spaceB = (Random.g() % 40 + 20) / 255;
            _loc2_ = new ColorMatrixFilter(new Array(1,1,spaceR,0,0,1,1,spaceG,0,0,1,1,spaceB,0,0,0,0,0,1,0));
            Galaxy.aplyColorsToTexture(25,_loc2_);
            Galaxy.aplyColorsToTexture(27,_loc2_);
            _loc3_ = 28;
            while(_loc3_ <= 30)
            {
               Galaxy.aplyColorsToTexture(_loc3_,new ColorMatrixFilter(new Array(Random.rnd() * 0.3 + 0.2,Random.rnd() * 0.3 + 0.2,spaceR,0,0,Random.rnd() * 0.3 + 0.2,Random.rnd() * 0.3 + 0.2,spaceG,0,0,Random.rnd() * 0.3 + 0.2,Random.rnd() * 0.3 + 0.2,spaceB,0,0,0,0,0,1,0)));
               _loc3_++;
            }
         }
      }
      
      override public function constructor() : void
      {
         l1.x = 820 / 2;
         l1.scaleX = 820 / 256;
         l1.x_repeat = 820 / 256;
         l2.x = 820 / 2;
         l2.scaleX = 820 / 256;
         l2.x_repeat = 820 / 256;
         shadow.x = 820 / 2;
         shadow.scaleX = 820 / 32;
         if(currentTextures == -1)
         {
            createBGtextures(Math.random() * 300);
         }
         bgPlanets.length = 0;
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_.name == "p")
            {
               bgPlanets.push(_loc1_);
            }
         }
      }
      
      public function seed(param1:int, param2:Boolean = false) : void
      {
         var _loc7_:Number = NaN;
         var _loc9_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc5_:Number = NaN;
         var _loc6_:MSprite = null;
         if(!param2)
         {
            Random.seed(param1);
            _loc7_ = 1 + Random.g() % 100 / 100;
            _loc9_ = Random.g() % 600 / 600 * 6.283185307179586;
            _loc4_ = Math.sin(_loc9_) * _loc7_;
            _loc8_ = Math.cos(_loc9_) * _loc7_;
            l1.x_shift_speed = _loc4_ / -4000;
            l1.y_shift_speed = _loc8_ / -4000;
            l2.x_shift_speed = _loc4_ / -2000;
            l2.y_shift_speed = _loc8_ / -2000;
            _loc5_ = 0.5;
            for each(var _loc3_:MSprite in bgPlanets)
            {
               _loc3_.xSpeed = _loc4_ * _loc3_.scale * 0.04;
               _loc3_.ySpeed = _loc8_ * _loc3_.scale * 0.04;
               _loc3_.x = Random.g() % 820;
               _loc3_.y = Random.g() % 480;
               _loc3_.scale = 0.3 + Random.g() % 100 / 100 * _loc5_;
               _loc5_ += 0.5;
            }
            bgPlanets.sortOn("scale",16);
            for each(_loc3_ in bgPlanets)
            {
               _loc3_.parent.addChild(_loc3_);
            }
            if(shadow)
            {
               _loc6_ = shadow;
               _loc3_.parent.addChild(shadow);
               shadow = _loc6_;
            }
         }
         createBGtextures(param1);
      }
      
      override public function update() : void
      {
         if(MStage.currentScene is GameplayScene || MStage.currentScene is MapScene)
         {
            l1.x_shift += GameplayScene.xSpeed / -8000;
            l1.y_shift += GameplayScene.ySpeed / -8000;
            l2.x_shift += GameplayScene.xSpeed / -4000;
            l2.y_shift += GameplayScene.ySpeed / -4000;
            for each(var _loc1_:MSprite in bgPlanets)
            {
               _loc1_.x += GameplayScene.xSpeed * 0.2 * _loc1_.scale;
               _loc1_.y += GameplayScene.ySpeed * 0.2 * _loc1_.scale;
            }
         }
         for each(_loc1_ in bgPlanets)
         {
            if(_loc1_.x < -_loc1_.w_Global)
            {
               _loc1_.x = 820 + _loc1_.w_Global;
            }
            else if(_loc1_.x > 820 + _loc1_.w_Global)
            {
               _loc1_.x = -_loc1_.w_Global;
            }
            if(_loc1_.y < -_loc1_.h_Global)
            {
               _loc1_.y = 480 + _loc1_.h_Global;
            }
            else if(_loc1_.y > 480 + _loc1_.h_Global)
            {
               _loc1_.y = -_loc1_.h_Global;
            }
         }
      }
   }
}

