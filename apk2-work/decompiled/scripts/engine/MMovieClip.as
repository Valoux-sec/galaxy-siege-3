package engine
{
   import engine.tween.TimeLineField;
   import engine.tween.TimelineKeyframe;
   import engine.uk.co.bigroom.utils.ObjectPool;
   
   public class MMovieClip extends MSprite
   {
      
      public var timeline:Array;
      
      public var isPlaying:Boolean;
      
      public var delay:int;
      
      public function MMovieClip()
      {
         super();
         timeline = [];
      }
      
      public static function timelineToXML(param1:Array) : String
      {
         var _loc3_:String = "";
         for each(var _loc4_:TimeLineField in param1)
         {
            if(_loc3_)
            {
               _loc3_ += "|";
            }
            _loc3_ += _loc4_.fieldName + "{" + _loc4_.loopFrameNum + "{" + _loc4_.type;
            for each(var _loc2_:TimelineKeyframe in _loc4_.frames)
            {
               _loc3_ += "{" + _loc2_.call + "}" + _loc2_.value + "}" + _loc2_.time + "}" + _loc2_.smooth;
            }
         }
         return _loc3_;
      }
      
      public static function lineFromXML(param1:Object) : Array
      {
         var _loc6_:Array = null;
         var _loc3_:Array = null;
         var _loc7_:TimeLineField = null;
         var _loc4_:TimelineKeyframe = null;
         var _loc5_:String = param1["t"];
         var _loc2_:Array = [];
         var _loc8_:Array = _loc5_.split("|");
         for each(_loc5_ in _loc8_)
         {
            _loc6_ = _loc5_.split("{");
            _loc7_ = ObjectPool.getObject(TimeLineField);
            _loc7_.fieldName = _loc6_.shift();
            _loc7_.loopFrameNum = parseInt(_loc6_.shift());
            _loc7_.type = parseInt(_loc6_.shift());
            while(_loc6_.length > 0)
            {
               _loc3_ = (_loc6_.shift() as String).split("}");
               _loc4_ = ObjectPool.getObject(TimelineKeyframe);
               _loc4_.call = _loc3_[0];
               _loc4_.time = parseInt(_loc3_[2]);
               _loc4_.smooth = parseInt(_loc3_[3]);
               if(_loc7_.type === 0)
               {
                  _loc4_.value = parseFloat(_loc3_[1]);
               }
               else if(_loc7_.type === 1)
               {
                  _loc4_.value = int(parseFloat(_loc3_[1]));
               }
               else
               {
                  _loc4_.value = _loc3_[1] === "true";
               }
               _loc7_.frames.push(_loc4_);
            }
            _loc2_.push(_loc7_);
         }
         return _loc2_;
      }
      
      public function resetTimeLine() : void
      {
         for each(var _loc1_:TimeLineField in timeline)
         {
            _loc1_.reset(this);
         }
      }
      
      override internal function newPreConstruction() : void
      {
         disposeTimeLine();
         isPlaying = true;
         super.newPreConstruction();
      }
      
      override public function constructor() : void
      {
         resetTimeLine();
      }
      
      override internal function updateInner() : void
      {
         if(isPlaying)
         {
            if(delay > 0)
            {
               delay = delay - 1;
            }
            else
            {
               for each(var _loc1_:TimeLineField in timeline)
               {
                  _loc1_.update();
               }
            }
         }
         super.updateInner();
      }
      
      public function randomDelay1to2sec() : void
      {
         delay = 30 + Math.random() * 120;
      }
      
      public function cloneTimeLine() : Array
      {
         var _loc1_:Array = [];
         for each(var _loc2_:TimeLineField in timeline)
         {
            _loc1_.push(_loc2_.clone());
         }
         return _loc1_;
      }
      
      public function setTimeLine(param1:Array) : void
      {
         disposeTimeLine();
         for each(var _loc2_:TimeLineField in param1)
         {
            timeline.push(_loc2_.clone());
         }
      }
      
      public function stop() : void
      {
         isPlaying = false;
      }
      
      public function stopRecursive() : void
      {
         isPlaying = false;
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MMovieClip)
            {
               (_loc1_ as MMovieClip).stopRecursive();
            }
         }
      }
      
      public function playRecursive() : void
      {
         isPlaying = true;
         for each(var _loc1_:MDisplayObject in childrens)
         {
            if(_loc1_ is MMovieClip)
            {
               (_loc1_ as MMovieClip).playRecursive();
            }
         }
      }
      
      public function play() : void
      {
         isPlaying = true;
      }
      
      public function disposeTimeLine() : void
      {
         while(timeline.length > 0)
         {
            (timeline.pop() as TimeLineField).dispose();
         }
      }
      
      public function setX(param1:Number) : void
      {
         x = param1;
      }
      
      public function setY(param1:Number) : void
      {
         y = param1;
      }
      
      public function setR(param1:Number) : void
      {
         r = param1;
      }
      
      public function setA(param1:Number) : void
      {
         alpha = param1;
      }
      
      public function setScale(param1:Number) : void
      {
         scale = param1;
      }
      
      public function setTintR(param1:Number) : void
      {
         tintR = param1;
      }
      
      public function setTintG(param1:Number) : void
      {
         tintG = param1;
      }
      
      public function setTintB(param1:Number) : void
      {
         tintB = param1;
      }
      
      public function setxSpeed(param1:Number) : void
      {
         xSpeed = param1;
      }
      
      public function setySpeed(param1:Number) : void
      {
         ySpeed = param1;
      }
      
      public function setrSpeed(param1:Number) : void
      {
         rSpeed = param1;
      }
      
      public function setanimation(param1:int) : void
      {
         animation = param1;
      }
      
      public function setframe(param1:int) : void
      {
         frame = param1;
      }
      
      public function setanimSpeed(param1:Number) : void
      {
         animSpeed = param1;
      }
      
      public function setvisible(param1:Boolean) : void
      {
         visible = param1;
      }
      
      public function setscaleX(param1:Number) : void
      {
         scaleX = param1;
      }
      
      public function setscaleY(param1:Number) : void
      {
         scaleY = param1;
      }
   }
}

