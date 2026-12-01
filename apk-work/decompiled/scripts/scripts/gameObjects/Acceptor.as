package gameObjects
{
   import engine.MDisplayObjectContainer;
   import engine.MSprite;
   import engine.sound.Sounder;
   import engine.system.Settings;
   import flash.geom.Rectangle;
   import gameObjects.scenes.Hangar;
   
   public class Acceptor extends MSprite
   {
      
      public var isSingle:Boolean;
      
      public var rect:Rectangle;
      
      public var currentModule:Module;
      
      public var modules:Array = [];
      
      public function Acceptor()
      {
         super();
         rect = new Rectangle(-25,-25,50,50);
      }
      
      override public function constructor() : void
      {
         modules.length = 0;
         currentModule = null;
      }
      
      public function canAccept(param1:Module) : Boolean
      {
         return true;
      }
      
      public function align(param1:Module) : void
      {
         if(canAccept(param1))
         {
            if(isSingle)
            {
               param1.toX = x_Global;
               param1.toY = y_Global;
            }
         }
      }
      
      public function save(param1:String) : void
      {
         var _loc2_:Array = [];
         for each(var _loc3_:Module in modules)
         {
            _loc2_.push(_loc3_.save());
         }
         Settings.write(param1,_loc2_.join("#"));
      }
      
      public function clear() : void
      {
         var _loc1_:Module = null;
         while(modules.length > 0)
         {
            _loc1_ = modules[0];
            detach(_loc1_);
            _loc1_.remove();
         }
      }
      
      public function load(param1:String, param2:MDisplayObjectContainer) : void
      {
         var _loc6_:Array = null;
         var _loc5_:Module = null;
         clear();
         var _loc3_:Array = [];
         var _loc4_:String = Settings.read(param1,"");
         if(_loc4_)
         {
            _loc6_ = _loc4_.split("#");
            while(_loc6_.length > 0)
            {
               _loc5_ = Module.load(_loc6_.pop());
               param2.addChild(_loc5_);
               accept(_loc5_,true);
            }
            realignAll(true);
         }
      }
      
      public function detach(param1:Module) : void
      {
         modules.splice(modules.indexOf(param1),1);
         param1.acceptor = null;
         currentModule = null;
         if(!isSingle)
         {
            realignAll();
         }
      }
      
      public function accept(param1:Module, param2:Boolean = false) : void
      {
         if(name == "trash")
         {
            if(param1.isPremium)
            {
               Hangar.currentScene.defaultAcceptor.accept(param1);
               return;
            }
            Sounder.snd(18);
            Hangar.crystals += Math.floor(param1.price / 2 + 0.6);
            param1.remove();
            Coin.spawn();
            Hangar.currentScene.refreshCounters();
            Hangar.currentScene.descModule(null);
            return;
         }
         align(param1);
         param1.acceptor = this;
         modules.push(param1);
         currentModule = param1;
         if(!param2)
         {
            realignAll();
         }
      }
      
      public function realignAll(param1:Boolean = false) : void
      {
         var _loc6_:int = 0;
         var _loc7_:int = 0;
         var _loc2_:Number = NaN;
         var _loc4_:Number = NaN;
         modules.sortOn(["priority","x"],16);
         var _loc3_:Number = rect.left + 25;
         var _loc5_:Number = rect.top + 25;
         if(rect.height < 120)
         {
            _loc6_ = 1000000;
            _loc4_ = (rect.width - 50) / modules.length;
         }
         else
         {
            _loc6_ = rect.width / 50;
            _loc7_ = Math.ceil(modules.length / _loc6_);
            if(_loc7_ < 2)
            {
               ySpeed = 0;
            }
            else
            {
               _loc2_ = Math.min(50,(rect.height - 50) / (_loc7_ - 1));
            }
            _loc4_ = 50;
         }
         var _loc9_:int = 0;
         for each(var _loc8_:Module in modules)
         {
            _loc8_.toX = int(_loc3_ + x_Global);
            _loc8_.toY = int(_loc5_ + y_Global);
            if(++_loc9_ >= _loc6_)
            {
               _loc9_ = 0;
               _loc5_ += _loc2_;
               _loc3_ = rect.left + 25;
            }
            else
            {
               _loc3_ += _loc4_;
            }
            if(_loc2_ < 49 || _loc4_ < 49)
            {
               _loc8_.parent.addChild(_loc8_);
            }
         }
      }
   }
}

