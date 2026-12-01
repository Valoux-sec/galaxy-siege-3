package gameObjects
{
   import engine.Lib;
   import engine.MButton;
   import engine.MMovieClip;
   import engine.MSprite;
   import engine.sound.Sounder;
   import flash.geom.Point;
   import gameObjects.scenes.GameplayScene;
   
   public class NuclearExplode extends MSprite
   {
      
      private static var p:Point = new Point();
      
      public var radius:Number = 28;
      
      public var damage:int = 1;
      
      private var phase:Number;
      
      public function NuclearExplode()
      {
         super();
      }
      
      public static function explode() : void
      {
         var _loc2_:String = "nuclear";
         if((MButton.clickedButton.parent as Module).level > 1)
         {
            _loc2_ += (MButton.clickedButton.parent as Module).level;
         }
         var _loc1_:NuclearExplode = GameplayScene.spawnExplode(_loc2_,MButton.clickedButton.x_Global,MButton.clickedButton.y_Global) as NuclearExplode;
         _loc1_.xSpeed = GameplayScene.ship.xSpeed;
         _loc1_.ySpeed = GameplayScene.ship.ySpeed;
         GameplayScene.tryas(80);
         Module.buttonPressed();
      }
      
      override public function constructor() : void
      {
         Sounder.snd(26);
         phase = 0;
         GameplayScene.tryas(radius * damage);
      }
      
      override public function update() : void
      {
         var _loc1_:Number = NaN;
         var _loc2_:Number = NaN;
         var _loc4_:Number = NaN;
         var _loc9_:Number = NaN;
         var _loc7_:Number = NaN;
         var _loc6_:Number = NaN;
         var _loc8_:Number = NaN;
         var _loc5_:MMovieClip = null;
         phase += 1;
         if(phase >= radius)
         {
            remove();
         }
         else
         {
            _loc1_ = 100 + phase * 20;
            _loc1_ *= _loc1_;
            for each(var _loc3_:Unit in Unit.enemies)
            {
               _loc2_ = _loc3_.x_Global - x_Global;
               _loc4_ = _loc3_.y_Global - y_Global;
               if(_loc2_ * _loc2_ + _loc4_ * _loc4_ <= _loc1_)
               {
                  p.x = _loc2_;
                  p.y = _loc4_;
                  p.normalize(damage);
                  _loc3_.damageIt(damage,p.x,p.y);
               }
            }
            if(phase <= radius / 3)
            {
               _loc9_ = 5 / phase;
               _loc7_ = 0;
               while(_loc7_ < 6.283185307179586)
               {
                  _loc6_ = Math.cos(_loc7_) * phase * 15;
                  _loc8_ = Math.sin(_loc7_) * phase * 15;
                  if(GameplayScene.isGround(_loc6_ + x,_loc8_ + y))
                  {
                     Galaxy.clearTile((_loc6_ + x) / 50,(_loc8_ + y) / 50);
                     _loc5_ = Lib.loadObject("groundD") as MMovieClip;
                     _loc5_.x = _loc6_ + x;
                     _loc5_.y = _loc8_ + y;
                     _loc5_.r = int(Math.random() * 4) * 3.141592653589793 / 2;
                     GameplayScene.currentScene.layer.addChild(_loc5_);
                  }
                  _loc7_ += _loc9_;
               }
               Galaxy.refreshMapTileView();
            }
         }
      }
   }
}

